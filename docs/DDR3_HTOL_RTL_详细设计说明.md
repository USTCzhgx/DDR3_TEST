# DDR3 HTOL 测试系统 RTL 详细设计说明

## 1. 文档概述

### 1.1 设计目标

本设计用于实现 DDR3 HTOL 测试系统中的 FPGA 侧 RTL 逻辑。每块 FPGA 板卡挂载两颗 DDR3 芯片，FPGA 通过 RS485 与上位机通信，接收测试命令后对指定 DDR3 芯片执行写、回读比对、循环回读比对以及循环写读测试，并将必要的状态或错误信息返回给上位机。

本设计仅覆盖 FPGA 内部 RTL 逻辑，不包含 PCB、电源、Flash、Socket、温箱、底板等硬件设计内容。

### 1.2 设计范围

本工程 RTL 设计包含以下内容：

- RS485 串口字节流接收与发送
- 上位机通信协议解析
- 命令分发与双芯片选择
- 两路 DDR3 测试核心
- 基于 Vivado MIG IP 的 DDR3 用户接口访问
- 返回帧组包
- 循环测试状态维护
- 错误统计与错误明细缓存

### 1.3 设计前提

- DDR3 控制器使用 Vivado 生成的 MIG IP 核
- 每颗 DDR3 芯片独立实例化一个 MIG 控制器
- 两颗 DDR3 芯片并行测试，互不抢占控制器资源
- 当前协议中的 `CKSM` 字段暂不参与校验
- 上位机发送的多字节字段按大端顺序解析

---

## 2. 系统总体架构

### 2.1 顶层结构

系统顶层文件为：

- `rtl/ddr3_htol_top.v`

顶层完成以下工作：

1. 例化两路 Vivado MIG IP
2. 例化 UART 收发模块
3. 例化协议解析、命令分发、测试核心和应答组包模块
4. 连接两颗 DDR3 的物理接口与各自 MIG 控制器
5. 输出初始化完成、忙、错误等状态指示

系统内部结构如下：

```text
                  +------------------+
RS485 RX -------> |   uart_top       |
                  +--------+---------+
                           |
                           v
                  +------------------+
                  | protocol_parser  |
                  +--------+---------+
                           |
                           v
                  +--------------------+
                  | command_dispatcher |
                  +----+----------+----+
                       |          |
              +--------+          +--------+
              v                            v
      +---------------+            +---------------+
      | chip_test_core|            | chip_test_core|
      |    DDR3_0     |            |    DDR3_1     |
      +-------+-------+            +-------+-------+
              |                            |
              v                            v
        +-----------+                +-----------+
        | MIG IP 0  |                | MIG IP 1  |
        +-----------+                +-----------+

                  +------------------+
                  | response_builder |
                  +--------+---------+
                           |
                           v
                  +------------------+
RS485 TX <------- |   uart_top       |
                  +------------------+
```

### 2.2 模块划分

| 模块 | 主要职责 |
|---|---|
| `uart_top` | 完成 UART 字节级收发 |
| `protocol_parser` | 将 UART 字节流解析为内部命令 |
| `command_dispatcher` | 判断目标芯片、启动测试核心、决定是否返回应答 |
| `chip_test_core` | 面向单颗 DDR3 的测试执行核心 |
| `response_builder` | 将内部响应字段组装成返回字节流 |
| `mig_7series_0 / mig_7series_1` | 两路 DDR3 控制器 IP |

### 2.3 时钟与复位

当前顶层以 `MIG0` 的 `ui_clk` 作为控制逻辑时钟：

```verilog
assign ctrl_clk = mig0_ui_clk;
assign ctrl_rst = mig0_ui_clk_sync_rst | ~sys_rst_n;
```

所有控制类模块均工作于 `ctrl_clk` 域。

当前设计默认两路 MIG 的应用接口可在同一控制时钟域下工作。若后续工程中两路 MIG 的 `ui_clk` 独立，则需要对跨时钟域信号补充 CDC 处理。

---

## 3. 上位机通信协议设计

### 3.1 通用字段

| 字段 | 长度 | 说明 |
|---|---:|---|
| 帧头 | 2 Byte | 命令帧固定为 `EB 90`，返回帧固定为 `FC 90` |
| `flag` | 1 Byte | 板卡选择，`0` 表示广播 |
| `chip` | 1 Byte | 芯片选择，`0` 表示两颗都执行，`1` 表示 DDR3_0，`2` 表示 DDR3_1 |
| `cmd` | 1 Byte | 命令码 |
| `addr` | 4 Byte | 起始地址 |
| `len` | 4 Byte | 访问长度 |
| `pattern` | 4 Byte | 测试数据模式 |
| `times` | 4 Byte | 循环次数 |
| `CKSM` | 1 Byte | 当前未启用 |

所有多字节字段均按大端顺序接收，例如：

```text
addr3 addr2 addr1 addr0
```

解析结果为：

```text
addr = {addr3, addr2, addr1, addr0}
```

### 3.2 支持命令

| 命令码 | 功能 |
|---|---|
| `0xFF` | 握手 / 停止循环 / 清状态 |
| `0x02` | 写 |
| `0x03` | 回读对比 |
| `0x05` | 循环回读对比 |
| `0x06` | 查询循环次数 |
| `0x07` | 查询状态 |
| `0x08` | 循环写读 |

### 3.3 命令帧格式

#### 3.3.1 短帧命令

适用于：

- `0xFF`
- `0x06`
- `0x07`

格式：

```text
EB 90 flag chip cmd CKSM
```

#### 3.3.2 长帧命令

适用于：

- `0x02`
- `0x03`
- `0x05`
- `0x08`

格式：

```text
EB 90 flag chip cmd
addr3 addr2 addr1 addr0
len3 len2 len1 len0
pattern3 pattern2 pattern1 pattern0
times3 times2 times1 times0
CKSM
```

### 3.4 返回帧格式

#### 3.4.1 `0xFF` 返回帧

```text
FC 90 flag chip FF
```

#### 3.4.2 `0x02` 返回帧

```text
FC 90 flag chip 02
```

#### 3.4.3 `0x03` 返回帧

```text
FC 90 flag chip 03
error_byte_num3 error_byte_num2 error_byte_num1 error_byte_num0
Dx Dx ...
```

其中每条错误明细 `Dx` 格式为：

```text
addr3 addr2 addr1 addr0 error_data
```

#### 3.4.4 `0x06` 返回帧

```text
FC 90 flag chip 06
times7 times6 times5 times4 times3 times2 times1 times0
```

#### 3.4.5 `0x07` 返回帧

```text
FC 90 flag chip 07 state
```

### 3.5 板号与芯片选择规则

#### 3.5.1 板号选择

协议解析模块只接受以下命令：

- `flag = 0`
- `flag = BOARD_ID`

若 `flag` 为其他值，则命令会被解析但不会对外产生有效命令脉冲。

#### 3.5.2 芯片选择

| `chip` 值 | 行为 |
|---|---|
| `0` | 两颗 DDR3 芯片同时执行 |
| `1` | 仅 DDR3_0 执行 |
| `2` | 仅 DDR3_1 执行 |

---

## 4. 顶层设计说明

### 4.1 DDR3 控制器组织方式

本设计采用双 MIG 架构：

- `mig_7series_0` 对应 DDR3_0
- `mig_7series_1` 对应 DDR3_1

当前接入的真实 MIG IP 为 native app interface 版本，用户侧关键宽度为：

- `app_addr[29:0]`
- `app_wdf_data[63:0]`
- `app_rd_data[63:0]`
- `app_wdf_mask[7:0]`

因此正式顶层参数按 `MIG_ADDR_WIDTH=30`、`MIG_DATA_WIDTH=64`、`MIG_MASK_WIDTH=8` 配置。

这样设计的优点是：

1. 两颗 DDR3 可独立测试
2. 双芯片广播命令可并行执行
3. 单颗芯片故障不会影响另一颗芯片测试路径
4. 控制逻辑更清晰，不需要在两个芯片之间仲裁同一套 DDR3 控制器

### 4.2 顶层状态指示

| 信号 | 说明 |
|---|---|
| `led_init_done` | 两路 MIG 均完成校准 |
| `led_busy` | 任一测试核心正在执行命令 |
| `led_error` | 任一测试核心出现循环测试错误 |

### 4.3 RS485 方向控制

UART 发送期间，顶层控制 RS485 为发送方向：

```verilog
assign rs485_de   = uart_tx_busy | uart_tx_en;
assign rs485_re_n = uart_tx_busy | uart_tx_en;
```

其含义为：

- UART 空闲时，RS485 处于接收状态
- UART 开始发字节或正在发字节时，RS485 切换为发送状态

---

## 5. `protocol_parser` 模块设计

### 5.1 模块职责

`protocol_parser` 负责将串口接收到的字节流转换为内部并行命令字段。

主要功能包括：

1. 识别命令帧头 `EB 90`
2. 区分短帧命令和长帧命令
3. 依序接收并拼接多字节字段
4. 根据 `BOARD_ID` 完成板号过滤
5. 通过 `cmd_valid/cmd_ready` 与下游模块握手

### 5.2 主要输出字段

| 字段 | 说明 |
|---|---|
| `cmd_flag` | 板号 |
| `cmd_chip` | 芯片号 |
| `cmd_code` | 命令码 |
| `cmd_addr` | 起始地址 |
| `cmd_len` | 长度 |
| `cmd_pattern` | 测试数据 |
| `cmd_times` | 循环次数 |
| `cmd_cksm` | 校验字节 |

### 5.3 状态机设计

```text
IDLE
  -> HEAD
  -> FLAG
  -> CHIP
  -> CMD
  -> BODY
  -> HOLD
  -> IDLE
```

| 状态 | 说明 |
|---|---|
| `IDLE` | 等待 `0xEB` |
| `HEAD` | 等待 `0x90` |
| `FLAG` | 接收板号 |
| `CHIP` | 接收芯片号 |
| `CMD` | 接收命令码，并判断是短帧还是长帧 |
| `BODY` | 接收剩余字段 |
| `HOLD` | 保持输出字段，直到下游接收完成 |

### 5.4 设计要点

- `0x02 / 0x03 / 0x05 / 0x08` 被识别为长帧
- 其余已支持命令按短帧处理
- `cmd_valid` 只在一整帧接收完成且板号匹配时拉高
- 即使命令属于其他板卡，内部寄存器仍可能被更新，但不会产生有效命令
- `CKSM` 当前只接收，不校验

---

## 6. `command_dispatcher` 模块设计

### 6.1 模块职责

`command_dispatcher` 负责：

1. 接收解析后的命令
2. 根据 `chip` 字段选择目标测试核心
3. 将命令参数同步下发给一个或两个 `chip_test_core`
4. 判断命令是否需要立即返回、延迟返回或不返回
5. 汇总双芯片状态
6. 触发 `response_builder` 生成应答帧

### 6.2 命令处理策略

| 命令 | 处理方式 |
|---|---|
| `0xFF` | 立即清状态，并立即返回 |
| `0x02` | 启动测试核心，完成后返回 |
| `0x03` | 启动测试核心，完成后返回错误统计和明细 |
| `0x05` | 启动后不主动返回 |
| `0x06` | 立即返回循环次数 |
| `0x07` | 立即返回状态 |
| `0x08` | 启动后不主动返回 |

### 6.3 双芯片命令规则

#### 6.3.1 `chip = 0` 的写命令

两颗芯片同时执行写操作，待两颗都完成后返回一帧统一应答。

#### 6.3.2 `chip = 0` 的回读对比命令

两颗芯片同时执行回读对比。

为了避免两颗芯片的错误明细混合在一起，当前实现采用两帧返回：

```text
FC 90 flag 01 03 ...
FC 90 flag 02 03 ...
```

即分别返回 DDR3_0 和 DDR3_1 的结果。

#### 6.3.3 `chip = 0` 的查询次数

返回两颗芯片中较小的 `cycle_times`，表示双芯片共同完成的最小进度。

#### 6.3.4 `chip = 0` 的查询状态

返回两颗芯片 `error_state` 的逻辑或：

```text
任意一颗芯片异常 -> 返回异常
两颗芯片均正常 -> 返回正常
```

### 6.4 状态机设计

```text
IDLE
  -> WAIT_OP
  -> SEND_RSP0
  -> SEND_RSP1
  -> IDLE
```

| 状态 | 说明 |
|---|---|
| `IDLE` | 等待新命令 |
| `WAIT_OP` | 等待一个或两个测试核心完成 |
| `SEND_RSP0` | 发送第一帧响应 |
| `SEND_RSP1` | 当 `chip=0` 且命令为 `0x03` 时，发送第二帧响应 |

### 6.5 停止优先级

`0xFF` 同时承担握手与停止功能。

当收到 `0xFF` 时：

- 对目标芯片发出 `clear`
- 清除测试逻辑状态
- 不复位 MIG 本体
- 立即返回握手应答

这样可以让循环测试在不中断 DDR3 控制器初始化状态的前提下快速停止。

---

## 7. `chip_test_core` 模块设计

### 7.1 模块职责

每颗 DDR3 芯片对应一个 `chip_test_core`。

该模块负责：

1. 接收测试命令及其参数
2. 通过 MIG app 接口完成 DDR3 顺序读写
3. 执行数据比对
4. 维护忙状态、循环次数、错误状态和错误数量
5. 在非循环回读场景下保存错误明细

### 7.2 支持命令

| 命令 | 功能 |
|---|---|
| `0x02` | 顺序写 |
| `0x03` | 顺序读并比对 |
| `0x05` | 循环读并比对 |
| `0x08` | 循环写读 |

### 7.3 状态寄存器

| 信号 | 说明 |
|---|---|
| `busy` | 当前是否正在执行测试 |
| `done` | 当前命令完成脉冲 |
| `error_state` | 循环测试中是否曾出现错误 |
| `cycle_times` | 已完成循环次数 |
| `error_byte_num` | 最近一次回读对比累计发现的错误 byte 数 |

### 7.4 测试命令行为

#### 7.4.1 `0x02` 顺序写

从 `addr` 开始，连续写入 `len` 个测试地址。

每个地址写入的数据由 `pattern` 扩展得到。

#### 7.4.2 `0x03` 回读对比

从 `addr` 开始，连续读取 `len` 个测试地址，并将读回数据与期望数据逐 byte 对比。

若发现错误：

- `error_byte_num` 累加错误 byte 数
- 将错误地址与错误数据写入错误 FIFO

#### 7.4.3 `0x05` 循环回读对比

循环执行回读比对。

每完成一次从 `addr` 到 `addr + len - 1` 的完整扫描：

- `cycle_times += 1`

若读回数据错误：

- `error_state` 置 1

该命令不主动返回错误明细。

#### 7.4.4 `0x08` 循环写读

循环执行以下过程：

```text
写 pattern
读 pattern 并比对
写 ~pattern
读 ~pattern 并比对
继续交替
```

每完成一轮完整写读：

- `cycle_times += 1`

若出现错误：

- `error_state` 置 1

### 7.5 `times` 字段语义

| `times` 值 | 含义 |
|---|---|
| `0` | 无限循环，直到收到 `0xFF` |
| `> 0` | 达到指定次数后自动停止 |

### 7.6 状态机设计

```text
IDLE
  -> WRITE_REQ
  -> READ_REQ
  -> READ_WAIT
  -> LOOP_NEXT
  -> DONE
  -> IDLE
```

| 状态 | 说明 |
|---|---|
| `IDLE` | 等待新命令 |
| `WRITE_REQ` | 向 MIG 发送写地址和写数据 |
| `READ_REQ` | 向 MIG 发送读地址 |
| `READ_WAIT` | 等待 MIG 返回读数据 |
| `LOOP_NEXT` | 判断是否进入下一轮循环 |
| `DONE` | 输出命令完成脉冲 |

### 7.7 Pattern 扩展

协议中的 `pattern` 为 32 bit，而 MIG 用户数据宽度通常大于 32 bit。

当前设计将 `pattern` 按 32 bit 复制扩展到整个 `MIG_DATA_WIDTH`：

```text
MIG_DATA_WIDTH = 64 时：
app_wdf_data = {pattern, pattern}
```

若处于 `0x08` 的反相阶段，则使用：

```text
~pattern
```

### 7.8 地址处理

当前实现保留参数：

```verilog
ADDR_SHIFT
```

用于后续根据 MIG 地址语义对协议地址进行移位映射。

当前默认：

```verilog
ADDR_SHIFT = 0
```

即协议地址直接作为测试逻辑地址使用。

### 7.9 错误明细 FIFO

错误 FIFO 用于保存非循环回读对比时的错误明细，格式为：

```text
{addr[31:0], error_data[7:0]}
```

设计原则如下：

- `error_byte_num` 统计真实错误 byte 总数
- FIFO 只保存有限条明细
- 若错误数量超过 FIFO 深度，计数继续增加，但仅保留前若干条明细
- 循环类命令不主动返回明细，只更新状态

---

## 8. `response_builder` 模块设计

### 8.1 模块职责

`response_builder` 将调度模块给出的结构化响应转换为串行字节流，并送回 UART 发送模块。

### 8.2 支持响应类型

| 响应类型 | 说明 |
|---|---|
| 固定长度响应 | `0xFF`、`0x02`、`0x06`、`0x07` |
| 可变长度响应 | `0x03` |

### 8.3 固定长度响应

固定响应由内部寄存器中的：

- `rsp_flag`
- `rsp_chip`
- `rsp_cmd`
- `rsp_cycle_times`
- `rsp_state`

按协议顺序依次输出。

### 8.4 `0x03` 可变长度响应

`0x03` 响应分为两部分：

1. 固定头部和错误总数
2. 若存在错误明细，则继续从错误 FIFO 中读取并追加输出

输出顺序为：

```text
FC 90 flag chip 03 error_byte_num[31:0] detail...
```

错误明细逐条发送，每条 5 Byte。

### 8.5 握手机制

与 UART 之间采用：

- `tx_byte_valid`
- `tx_byte_ready`

与错误 FIFO 之间采用：

- `error_detail_valid`
- `error_detail_ready`

这样可以保证：

1. UART 忙时不会丢字节
2. 错误明细只有在真正准备发送时才被取出

---

## 9. `reset_stop_ctrl` 相关设计说明

当前实现没有单独拆出 `reset_stop_ctrl` 文件，而是将其功能分散在：

- `command_dispatcher`
- `chip_test_core`

中实现。

### 9.1 停止命令行为

当收到 `0xFF` 时：

1. 停止正在执行的循环测试
2. 清空错误 FIFO
3. 清零 `error_state`
4. 清零 `cycle_times`
5. 清除 `busy`
6. 保持 MIG 控制器本身不被复位

### 9.2 设计原因

不直接复位 MIG 的原因是：

- MIG 完成校准后重新复位代价较大
- 测试中断本质上只需要停止业务逻辑，不需要破坏 DDR3 控制器状态
- 软清测试逻辑可以更快恢复到可接收新命令的状态

---

## 10. 双芯片并行设计

### 10.1 设计原则

每颗 DDR3 使用独立 MIG 与独立 `chip_test_core`：

- 逻辑清晰
- 并行度高
- 单芯片测试互不影响

### 10.2 并发行为

当 `chip = 0` 时：

- 两个测试核心同时收到相同命令参数
- 两个测试核心各自通过本地 MIG 接口执行命令
- 调度模块根据命令类型决定：
  - 等待两者都完成后统一返回
  - 还是分两帧分别返回

### 10.3 状态聚合

| 查询项 | `chip = 0` 返回策略 |
|---|---|
| 循环次数 | 两颗芯片 `cycle_times` 的较小值 |
| 错误状态 | 两颗芯片 `error_state` 的逻辑或 |

---

## 11. 当前实现中的设计取舍

### 11.1 保持 MIG 为外部 IP

本工程只对 MIG 进行例化和接口连接，不在 RTL 中重新实现 DDR3 控制器逻辑。

原因：

- MIG 属于成熟 IP
- DDR3 时序复杂，不适合在当前项目中手写控制器
- 项目重点在测试流程与协议逻辑

### 11.2 `CKSM` 暂不校验

当前协议文档明确说明 `CKSM` 暂未使用，因此 RTL 仅保留字段，不执行校验逻辑。

### 11.3 `chip = 0` 的 `0x03` 使用两帧返回

如果将两颗芯片的错误明细混合在一帧中，会失去来源区分。

当前采用两帧分别返回，优点是：

- 与现有协议兼容度高
- 错误归属清晰
- 上位机处理简单

### 11.4 地址单位暂以逻辑测试地址处理

当前 `addr` 与 `len` 被视为逻辑测试地址单位，而不是强行绑定为 byte 地址。

这样做可以在后续确定 MIG 地址映射规则后，通过 `ADDR_SHIFT` 调整，而不需要重写测试主逻辑。

---

## 12. 文件说明

### 12.1 RTL 文件

| 文件 | 说明 |
|---|---|
| `rtl/ddr3_htol_top.v` | 系统顶层 |
| `rtl/uart_top.v` | UART 顶层 |
| `rtl/uart_rx.v` | UART 接收 |
| `rtl/uart_tx.v` | UART 发送 |
| `rtl/protocol_parser.v` | 协议解析 |
| `rtl/command_dispatcher.v` | 命令分发 |
| `rtl/chip_test_core.v` | 单颗 DDR3 测试核心 |
| `rtl/response_builder.v` | 应答组包 |

### 12.2 后续可扩展方向

后续若继续完善系统，可考虑：

1. 明确并固化 `addr` 与 MIG 地址之间的最终映射关系
2. 增加错误 FIFO overflow 标志并回传
3. 增加 checksum 校验
4. 对双 MIG 不同时钟域场景补充 CDC
5. 将 MIG 访问进一步抽象成独立访问层，便于复用
