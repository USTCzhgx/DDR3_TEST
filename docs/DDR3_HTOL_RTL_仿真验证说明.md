# DDR3 HTOL 测试系统 RTL 仿真验证说明

## 1. 文档概述

### 1.1 文档目的

本文档用于说明 DDR3 HTOL 测试系统 RTL 当前阶段的仿真验证方案、验证边界、仿真结构及各测试文件职责。

当前项目的验证目标是：

> 在不依赖真实 DDR3 芯片、也不依赖真实 Vivado MIG IP 的前提下，验证 FPGA 控制逻辑 RTL 是否满足既定协议和功能要求。

因此，本文档重点关注：

- 协议解析是否正确
- 命令分发是否正确
- 单芯片测试核心状态机是否正确
- 返回帧组包是否正确
- 双芯片广播命令是否正确
- 顶层控制逻辑串联后是否能够完成完整流程

### 1.2 当前阶段不验证的内容

当前阶段不验证以下内容：

- 真实 DDR3 芯片时序
- DDR3 DQ/DQS 物理接口
- MIG 初始化、校准与底层调度行为
- PCB 级信号完整性
- Flash 启动与固化流程
- 实际 RS485 收发器硬件特性

原因是：

1. 当前项目阶段的重点是控制逻辑 RTL
2. 真实 MIG IP 尚未接入
3. 若直接引入 DDR3 memory model，会显著增加仿真复杂度，但对当前阶段的控制逻辑验证帮助有限

---

## 2. 仿真验证总体思路

### 2.1 分层验证策略

当前仿真采用“两层结构”：

1. **模块级仿真**
2. **控制逻辑级整机仿真**

其关系如下：

```text
模块级仿真
├── protocol_parser_tb
├── response_builder_tb
├── chip_test_core_tb
└── command_dispatcher_tb

控制逻辑级整机仿真
└── ddr3_htol_ctrl_top_tb
        ├── ddr3_htol_ctrl_top
        ├── mig_stub_0
        └── mig_stub_1
```

### 2.2 为什么当前不需要 DDR3 仿真模型

本项目当前要验证的是控制逻辑端 RTL，而不是 DDR3 控制器本身。

因此，只要能够在 MIG 用户接口侧模拟出以下行为，就足以验证当前设计：

- `app_rdy`
- `app_wdf_rdy`
- `app_rd_data_valid`
- `app_rd_data`
- `init_calib_complete`

这些信号已经足够支撑：

- 写操作流程
- 读操作流程
- 回读比对
- 循环测试
- 状态更新
- 错误返回

因此，在当前阶段使用 `mig_stub` 比引入真实 MIG 与 DDR3 memory model 更合适。

---

## 3. 仿真环境

### 3.1 仿真工具

当前使用：

- ModelSim SE-64 10.4

可执行文件路径：

```text
D:\modeltech64_10.4\win64\
```

### 3.2 当前已确认的工具状态

已确认：

- `vlog` 可以正常编译 Verilog 文件
- `vsim` 可以正常运行仿真
- 当前工程下所有已有 testbench 均可在 ModelSim 中运行

---

## 4. 仿真文件组织

### 4.1 RTL 文件

| 文件 | 说明 |
|---|---|
| `rtl/protocol_parser.v` | 协议解析 |
| `rtl/response_builder.v` | 应答组包 |
| `rtl/chip_test_core.v` | 单颗 DDR3 测试核心 |
| `rtl/command_dispatcher.v` | 命令调度 |
| `rtl/uart_rx.v` | UART 接收 |
| `rtl/uart_tx.v` | UART 发送 |
| `rtl/uart_top.v` | UART 顶层 |

### 4.2 仿真辅助文件

| 文件 | 说明 |
|---|---|
| `sim/mig_stub.v` | 用于替代真实 MIG 的行为级 stub |
| `sim/ddr3_htol_ctrl_top.v` | 不依赖真实 MIG 的仿真专用控制顶层 |

### 4.3 Testbench 文件

| 文件 | 说明 |
|---|---|
| `sim/protocol_parser_tb.v` | 协议解析模块测试 |
| `sim/response_builder_tb.v` | 应答组包模块测试 |
| `sim/chip_test_core_tb.v` | 单颗 DDR3 测试核心测试 |
| `sim/command_dispatcher_tb.v` | 命令调度模块测试 |
| `sim/ddr3_htol_ctrl_top_tb.v` | 控制逻辑级整机测试 |

---

## 5. 模块级仿真说明

## 5.1 `protocol_parser_tb`

### 5.1.1 验证对象

```text
rtl/protocol_parser.v
```

### 5.1.2 验证内容

- 短帧命令解析
- 长帧命令解析
- 多字节字段大端拼接
- 非本板命令过滤

### 5.1.3 当前覆盖用例

1. 短帧命令：

```text
EB 90 01 02 07 00
```

检查输出：

- `cmd_flag = 01`
- `cmd_chip = 02`
- `cmd_code = 07`
- `cmd_cksm = 00`

2. 长帧命令：

```text
EB 90 00 01 03
12 34 56 78
00 00 00 10
AA 55 CC 33
00 00 00 05
5A
```

检查输出：

- `cmd_addr = 0x12345678`
- `cmd_len = 0x00000010`
- `cmd_pattern = 0xAA55CC33`
- `cmd_times = 0x00000005`

3. 错误板号过滤：

```text
flag = 02
BOARD_ID = 01
```

检查：

- `cmd_valid` 不拉高

---

## 5.2 `response_builder_tb`

### 5.2.1 验证对象

```text
rtl/response_builder.v
```

### 5.2.2 验证内容

- 固定长度响应组包
- 可变长度错误明细响应
- `error_detail_ready` 读取握手

### 5.2.3 当前覆盖用例

1. `0x06` 查询循环次数响应：

```text
FC 90 flag chip 06 times[63:0]
```

2. `0x07` 查询状态响应：

```text
FC 90 flag chip 07 state
```

3. `0x03` 回读对比响应：

```text
FC 90 flag chip 03 error_byte_num[31:0] addr[31:0] error_data
```

---

## 5.3 `chip_test_core_tb`

### 5.3.1 验证对象

```text
rtl/chip_test_core.v
```

### 5.3.2 验证内容

- 顺序写流程
- 回读比对流程
- 错误计数
- 错误 FIFO 写入
- 循环回读
- 无限循环停止
- `clear` 清状态行为

### 5.3.3 当前覆盖用例

1. `0x02` 写命令：

- `len = 3`
- 检查连续写次数为 3

2. `0x03` 回读对比：

- 人为返回错误数据
- 检查：
  - `error_byte_num`
  - `error_detail_valid`
  - `error_detail`

3. `0x05` 循环回读：

- `times = 2`
- 检查 `cycle_times = 2`

4. `0x08` 无限循环：

- `times = 0`
- 检查：
  - 测试可启动
  - `clear` 后：
    - `busy = 0`
    - `cycle_times = 0`
    - `error_state = 0`

### 5.3.4 说明

该 testbench 直接在 MIG app 侧构造简化读写反馈，不依赖真实 MIG。

---

## 5.4 `command_dispatcher_tb`

### 5.4.1 验证对象

```text
rtl/command_dispatcher.v
```

### 5.4.2 验证内容

- 单芯片启动
- 双芯片同时启动
- 查询类命令聚合逻辑
- `chip = 0` 的双帧回包策略
- 停止命令清状态行为

### 5.4.3 当前覆盖用例

1. `0x06`：

- `chip = 0`
- `chip0_cycle_times = 8`
- `chip1_cycle_times = 5`
- 检查返回较小值 `5`

2. `0x07`：

- `chip = 0`
- 其中一颗芯片异常
- 检查返回异常

3. `0x02`：

- `chip = 1`
- 检查仅启动 DDR3_0

4. `0x03`：

- `chip = 0`
- 检查两颗芯片都启动
- 检查返回两帧：
  - `chip = 1`
  - `chip = 2`

5. `0xFF`：

- `chip = 0`
- 检查两颗芯片都收到 clear

---

## 6. 控制逻辑级整机仿真说明

## 6.1 `mig_stub`

### 6.1.1 作用

`mig_stub` 用于在当前阶段替代真实 MIG IP。

### 6.1.2 模拟行为

它模拟以下内容：

- 初始化完成
- 写请求握手
- 读请求握手
- 读数据返回
- 内部简单 memory array

### 6.1.3 不模拟内容

它不模拟：

- DDR3 真实时序
- 校准过程
- bank / row / column 行为
- refresh
- burst 细节
- 物理层行为

因此它只适用于**控制逻辑级仿真**，不适用于 DDR3 物理层验证。

---

## 6.2 `ddr3_htol_ctrl_top`

### 6.2.1 作用

`ddr3_htol_ctrl_top` 是仿真专用顶层，用于替代正式工程中的真实顶层联调环境。

### 6.2.2 与正式顶层的区别

| 项目 | 正式顶层 | 仿真专用顶层 |
|---|---|---|
| DDR3 控制器 | `mig_7series_0/1` | `mig_stub_0/1` |
| DDR3 物理引脚 | 存在 | 不存在 |
| 目的 | 综合实现 | 控制逻辑仿真 |

### 6.2.3 保留的真实逻辑

仿真专用顶层仍保留：

- `uart_top`
- `protocol_parser`
- `command_dispatcher`
- 两路 `chip_test_core`
- `response_builder`

因此它能够验证完整控制链路。

---

## 6.3 `ddr3_htol_ctrl_top_tb`

### 6.3.1 验证对象

```text
sim/ddr3_htol_ctrl_top.v
```

### 6.3.2 验证内容

- UART 命令输入
- 协议解析
- 命令分发
- 两路测试核心联动
- 状态灯信号
- 停止命令链路

### 6.3.3 当前覆盖用例

1. `0x02` 单芯片写
2. `0x03` 单芯片回读对比
3. `0x05` 双芯片循环回读
4. `0x06` 查询循环次数
5. `0x08` 启动无限循环
6. `0xFF` 停止无限循环并清除忙状态

### 6.3.4 特殊说明

系统级仿真中，UART 时钟参数需要满足现有 UART RTL 的实现前提。

当前 testbench 使用：

```verilog
CLK_HZ   = 2_000_000
UART_BPS = 100_000
```

这样可以保证：

```verilog
BAUD_CNT_MAX / 16 > 0
```

避免 `uart_tx_busy` 因结束条件无法触发而一直保持高电平。

---

## 7. 当前仿真结果

### 7.1 模块级仿真结果

| Testbench | 结果 |
|---|---|
| `protocol_parser_tb` | 通过 |
| `response_builder_tb` | 通过 |
| `chip_test_core_tb` | 通过 |
| `command_dispatcher_tb` | 通过 |

### 7.2 控制逻辑级整机仿真结果

| Testbench | 结果 |
|---|---|
| `ddr3_htol_ctrl_top_tb` | 通过 |

### 7.3 ModelSim 执行结果摘要

所有 testbench 当前均已在 ModelSim 中完成：

- 编译通过
- 仿真通过
- 无编译错误
- 无仿真失败

---

## 8. 当前仿真覆盖范围总结

### 8.1 已覆盖内容

- 协议短帧解析
- 协议长帧解析
- 板号过滤
- 固定响应组包
- 错误明细响应组包
- 单芯片测试流程
- 双芯片调度流程
- 循环次数聚合
- 错误状态聚合
- `0x03` 双帧返回策略
- 控制逻辑级整机联通
- 无限循环停止逻辑

### 8.2 暂未覆盖内容

当前尚未覆盖：

1. 真实 MIG IP 行为
2. 真实 DDR3 芯片行为
3. DDR3 物理时序
4. 双 MIG 异步时钟域场景
5. FIFO overflow 场景的专门验证
6. `0x08` 多轮 `pattern / ~pattern` 交替验证的强化场景
7. checksum 功能

---

## 9. 后续建议

### 9.1 当前阶段建议继续补充的内容

在仍然不引入真实 MIG / DDR3 的前提下，后续最有价值的补充项包括：

1. 增加 `0x08` 多轮 pattern 翻转专项验证
2. 增加 FIFO overflow 专项验证
3. 增加错误注入场景下的 `0x05 / 0x08` 状态验证
4. 增加自动化运行脚本，统一执行全部 testbench

### 9.2 后续进入真实 DDR3 验证阶段时的建议

当需要进一步验证 MIG 与 DDR3 真实链路时，再引入：

- Vivado MIG example design
- 官方 DDR3 memory model
- MIG 官方仿真文件

届时应新增另一套验证层级，而不是替换当前控制逻辑级仿真。

