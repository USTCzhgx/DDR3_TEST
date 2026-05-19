# DDR3 HTOL 测试系统 RTL 模块接口说明

## 1. 文档概述

本文档用于说明 DDR3 HTOL 测试系统 RTL 中各模块的接口定义、端口含义及模块之间的握手关系。

本文档覆盖以下模块：

1. `ddr3_htol_top`
2. `uart_top`
3. `protocol_parser`
4. `command_dispatcher`
5. `chip_test_core`
6. `response_builder`
7. `mig_stub`
8. `ddr3_htol_ctrl_top`

---

## 2. 接口命名约定

### 2.1 时钟与复位

| 命名 | 说明 |
|---|---|
| `clk` | 模块工作时钟 |
| `rst` | 高有效同步复位 |
| `rst_n` | 低有效复位 |

### 2.2 握手信号

系统内部大量采用 `valid/ready` 握手机制：

| 信号 | 含义 |
|---|---|
| `valid` | 发送方表示当前数据有效 |
| `ready` | 接收方表示当前可以接收 |

当某个时钟沿满足：

```text
valid = 1 且 ready = 1
```

则认为该拍数据被成功传输。

### 2.3 字段命名

| 前缀 | 说明 |
|---|---|
| `cmd_` | 命令相关字段 |
| `rsp_` | 响应相关字段 |
| `chip0_` | DDR3_0 对应测试核心相关信号 |
| `chip1_` | DDR3_1 对应测试核心相关信号 |
| `app_` | MIG 用户接口侧信号 |

---

# 3. `ddr3_htol_top`

## 3.1 模块功能

正式工程顶层模块。负责：

- 例化两路 MIG IP
- 例化 UART、协议解析、命令调度、两路测试核心、响应组包模块
- 连接 DDR3 物理引脚
- 输出系统状态指示

## 3.2 参数说明

| 参数 | 默认值 | 说明 |
|---|---:|---|
| `BOARD_ID` | `8'h01` | 本板地址 |
| `UART_BAUD` | `115200` | UART 波特率 |
| `CTRL_CLK_HZ` | `100_000_000` | 控制逻辑时钟频率 |
| `MIG_ADDR_WIDTH` | `30` | MIG app 地址宽度，匹配当前 `mig_7series_0/1` IP |
| `MIG_DATA_WIDTH` | `64` | MIG app 数据宽度，匹配当前 `mig_7series_0/1` IP |
| `MIG_MASK_WIDTH` | `MIG_DATA_WIDTH/8` | MIG 写掩码宽度 |
| `DDR3_ADDR_WIDTH` | `16` | DDR3 地址线宽度，匹配当前 MIG 物理接口 |
| `DDR3_BA_WIDTH` | `3` | DDR3 Bank 地址宽度 |
| `DDR3_DQ_WIDTH` | `16` | DDR3 数据线宽度 |
| `DDR3_DQS_WIDTH` | `2` | DDR3 DQS 宽度 |
| `ERROR_FIFO_DEPTH` | `256` | 错误 FIFO 深度 |

## 3.3 端口说明

### 3.3.1 系统接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `sys_clk_p` | input | 1 | 外部差分参考时钟正端 |
| `sys_clk_n` | input | 1 | 外部差分参考时钟负端 |
| `clk_ref_p` | input | 1 | MIG 参考时钟正端 |
| `clk_ref_n` | input | 1 | MIG 参考时钟负端 |
| `sys_rst_n` | input | 1 | 系统复位，低有效 |

### 3.3.2 RS485 / UART 接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `rs485_rx` | input | 1 | RS485 接收输入 |
| `rs485_tx` | output | 1 | RS485 发送输出 |
| `rs485_de` | output | 1 | RS485 发送使能 |
| `rs485_re_n` | output | 1 | RS485 接收使能，低有效 |

### 3.3.3 DDR3_0 物理接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `ddr3_0_addr` | output | `DDR3_ADDR_WIDTH` | DDR3_0 地址线 |
| `ddr3_0_ba` | output | `DDR3_BA_WIDTH` | DDR3_0 Bank 地址 |
| `ddr3_0_ras_n` | output | 1 | DDR3_0 RAS |
| `ddr3_0_cas_n` | output | 1 | DDR3_0 CAS |
| `ddr3_0_we_n` | output | 1 | DDR3_0 WE |
| `ddr3_0_reset_n` | output | 1 | DDR3_0 复位 |
| `ddr3_0_ck_p` | output | 1 | DDR3_0 时钟正端 |
| `ddr3_0_ck_n` | output | 1 | DDR3_0 时钟负端 |
| `ddr3_0_cke` | output | 1 | DDR3_0 CKE |
| `ddr3_0_cs_n` | output | 1 | DDR3_0 片选 |
| `ddr3_0_dm` | output | `DDR3_DQS_WIDTH` | DDR3_0 数据掩码 |
| `ddr3_0_dq` | inout | `DDR3_DQ_WIDTH` | DDR3_0 数据线 |
| `ddr3_0_dqs_p` | inout | `DDR3_DQS_WIDTH` | DDR3_0 DQS 正端 |
| `ddr3_0_dqs_n` | inout | `DDR3_DQS_WIDTH` | DDR3_0 DQS 负端 |
| `ddr3_0_odt` | output | 1 | DDR3_0 ODT |

### 3.3.4 DDR3_1 物理接口

与 DDR3_0 对应，仅前缀改为 `ddr3_1_`。

### 3.3.5 状态接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `led_init_done` | output | 1 | 两路 MIG 均完成初始化 |
| `led_busy` | output | 1 | 任一路测试核心忙 |
| `led_error` | output | 1 | 任一路测试核心进入错误状态 |

---

# 4. `uart_top`

## 4.1 模块功能

UART 收发封装模块，内部例化：

- `uart_rx`
- `uart_tx`

## 4.2 参数说明

| 参数 | 默认值 | 说明 |
|---|---:|---|
| `CLK_FREQ` | `50_000_000` | UART 工作时钟频率 |
| `UART_BPS` | `115200` | 波特率 |

## 4.3 端口说明

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `clk` | input | 1 | UART 工作时钟 |
| `rst_n` | input | 1 | 低有效复位 |
| `uart_rxd` | input | 1 | UART 接收线 |
| `uart_rx_done` | output | 1 | 接收完成脉冲 |
| `uart_rx_data` | output | 8 | 接收字节 |
| `uart_tx_en` | input | 1 | 发送启动脉冲 |
| `uart_tx_data` | input | 8 | 待发送字节 |
| `uart_txd` | output | 1 | UART 发送线 |
| `uart_tx_busy` | output | 1 | UART 正在发送 |

---

# 5. `protocol_parser`

## 5.1 模块功能

将 UART 字节流解析为内部命令字段。

## 5.2 参数说明

| 参数 | 默认值 | 说明 |
|---|---:|---|
| `BOARD_ID` | `8'h01` | 本板板号 |

## 5.3 端口说明

### 5.3.1 时钟与复位

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `clk` | input | 1 | 工作时钟 |
| `rst` | input | 1 | 高有效复位 |

### 5.3.2 输入字节流接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `rx_byte_valid` | input | 1 | 输入字节有效 |
| `rx_byte` | input | 8 | 输入字节数据 |

### 5.3.3 命令输出接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `cmd_valid` | output | 1 | 当前解析出的命令有效 |
| `cmd_ready` | input | 1 | 下游可接收命令 |
| `cmd_flag` | output | 8 | 板号字段 |
| `cmd_chip` | output | 8 | 芯片字段 |
| `cmd_code` | output | 8 | 命令码 |
| `cmd_addr` | output | 32 | 起始地址 |
| `cmd_len` | output | 32 | 长度 |
| `cmd_pattern` | output | 32 | Pattern |
| `cmd_times` | output | 32 | 循环次数 |
| `cmd_cksm` | output | 8 | 校验字段 |

## 5.4 握手说明

当：

```text
cmd_valid = 1 且 cmd_ready = 1
```

表示一条命令被下游成功接收。

在 `cmd_valid` 未被接收前，命令字段保持稳定。

---

# 6. `command_dispatcher`

## 6.1 模块功能

负责命令分发、芯片选择、命令完成等待和响应请求生成。

## 6.2 输入命令接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `cmd_valid` | input | 1 | 输入命令有效 |
| `cmd_ready` | output | 1 | 当前可接收新命令 |
| `cmd_flag` | input | 8 | 板号 |
| `cmd_chip` | input | 8 | 芯片选择 |
| `cmd_code` | input | 8 | 命令码 |
| `cmd_addr` | input | 32 | 地址 |
| `cmd_len` | input | 32 | 长度 |
| `cmd_pattern` | input | 32 | Pattern |
| `cmd_times` | input | 32 | 次数 |
| `cmd_cksm` | input | 8 | 校验字段 |
| `mig_ready` | input | 1 | MIG 初始化完成标志 |

## 6.3 DDR3_0 测试核心接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `chip0_start` | output | 1 | 启动 DDR3_0 测试 |
| `chip0_clear` | output | 1 | 清除 DDR3_0 测试状态 |
| `chip0_cmd` | output | 8 | 下发给 DDR3_0 的命令 |
| `chip0_addr` | output | 32 | 地址 |
| `chip0_len` | output | 32 | 长度 |
| `chip0_pattern` | output | 32 | Pattern |
| `chip0_times` | output | 32 | 次数 |
| `chip0_done` | input | 1 | DDR3_0 当前命令完成 |
| `chip0_busy` | input | 1 | DDR3_0 忙 |
| `chip0_error_state` | input | 1 | DDR3_0 错误状态 |
| `chip0_cycle_times` | input | 64 | DDR3_0 循环次数 |
| `chip0_error_byte_num` | input | 32 | DDR3_0 最近回读错误 byte 数 |

## 6.4 DDR3_1 测试核心接口

与 DDR3_0 对应，仅前缀改为 `chip1_`。

## 6.5 响应请求接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `rsp_req_valid` | output | 1 | 当前有一帧待发送响应 |
| `rsp_req_ready` | input | 1 | 下游 `response_builder` 可接收 |
| `rsp_flag` | output | 8 | 返回帧 flag |
| `rsp_chip` | output | 8 | 返回帧 chip |
| `rsp_cmd` | output | 8 | 返回帧命令码 |
| `rsp_error_byte_num` | output | 32 | 错误 byte 总数 |
| `rsp_cycle_times` | output | 64 | 循环次数 |
| `rsp_state` | output | 8 | 状态 |
| `rsp_has_error_detail` | output | 1 | 是否附带错误明细 |

## 6.6 握手说明

当：

```text
rsp_req_valid = 1 且 rsp_req_ready = 1
```

表示一条响应请求被 `response_builder` 接收。

---

# 7. `chip_test_core`

## 7.1 模块功能

面向单颗 DDR3 芯片的测试执行核心。

## 7.2 参数说明

| 参数 | 默认值 | 说明 |
|---|---:|---|
| `MIG_ADDR_WIDTH` | `30` | MIG app 地址宽度 |
| `MIG_DATA_WIDTH` | `64` | MIG app 数据宽度 |
| `ERROR_FIFO_DEPTH` | `256` | 错误 FIFO 深度 |
| `ADDR_SHIFT` | `0` | 协议地址映射到 app 地址时的左移量 |

## 7.3 控制接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `clk` | input | 1 | 工作时钟 |
| `rst` | input | 1 | 高有效复位 |
| `init_calib_complete` | input | 1 | MIG 初始化完成 |
| `start` | input | 1 | 启动测试 |
| `clear` | input | 1 | 清除当前测试状态 |
| `cmd` | input | 8 | 命令码 |
| `addr` | input | 32 | 起始地址 |
| `len` | input | 32 | 长度 |
| `pattern` | input | 32 | 测试 pattern |
| `times` | input | 32 | 循环次数 |

## 7.4 状态输出接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `done` | output | 1 | 当前命令完成脉冲 |
| `busy` | output | 1 | 当前忙 |
| `error_state` | output | 1 | 循环测试错误状态 |
| `cycle_times` | output | 64 | 已完成循环次数 |
| `error_byte_num` | output | 32 | 回读对比累计错误 byte 数 |

## 7.5 错误明细 FIFO 接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `error_detail_valid` | output | 1 | 当前有错误明细可读 |
| `error_detail` | output | 40 | `{addr[31:0], error_data[7:0]}` |
| `error_detail_ready` | input | 1 | 下游准备读取错误明细 |

## 7.6 MIG app 接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `app_addr` | output | `MIG_ADDR_WIDTH` | MIG 地址 |
| `app_cmd` | output | 3 | MIG 命令，当前使用读/写 |
| `app_en` | output | 1 | 命令有效 |
| `app_rdy` | input | 1 | MIG 可接收命令 |
| `app_wdf_data` | output | `MIG_DATA_WIDTH` | 写数据 |
| `app_wdf_end` | output | 1 | 写数据结束 |
| `app_wdf_mask` | output | `MIG_DATA_WIDTH/8` | 写掩码 |
| `app_wdf_wren` | output | 1 | 写数据有效 |
| `app_wdf_rdy` | input | 1 | MIG 可接收写数据 |
| `app_rd_data` | input | `MIG_DATA_WIDTH` | 读回数据 |
| `app_rd_data_end` | input | 1 | 读数据结束 |
| `app_rd_data_valid` | input | 1 | 读数据有效 |

## 7.7 关键握手关系

### 7.7.1 写命令

写地址和写数据同时满足：

```text
app_en = 1
app_rdy = 1
app_wdf_wren = 1
app_wdf_rdy = 1
```

时认为一拍写事务被接受。

### 7.7.2 读命令

读命令在：

```text
app_en = 1
app_rdy = 1
```

时被 MIG 接收。

读数据在：

```text
app_rd_data_valid = 1
```

时有效。

---

# 8. `response_builder`

## 8.1 模块功能

将内部响应结构体转换为 UART 字节流。

## 8.2 响应请求接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `rsp_req_valid` | input | 1 | 响应请求有效 |
| `rsp_req_ready` | output | 1 | 当前可接收响应请求 |
| `rsp_flag` | input | 8 | flag |
| `rsp_chip` | input | 8 | chip |
| `rsp_cmd` | input | 8 | cmd |
| `rsp_error_byte_num` | input | 32 | 错误数量 |
| `rsp_cycle_times` | input | 64 | 循环次数 |
| `rsp_state` | input | 8 | 状态 |
| `rsp_has_error_detail` | input | 1 | 是否有错误明细 |

## 8.3 错误明细输入接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `error_detail_valid` | input | 1 | 当前错误明细有效 |
| `error_detail` | input | 40 | 错误明细 |
| `error_detail_ready` | output | 1 | 当前准备读取一条错误明细 |

## 8.4 UART 字节流输出接口

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `tx_byte_valid` | output | 1 | 当前输出字节有效 |
| `tx_byte_ready` | input | 1 | UART 侧可接收当前字节 |
| `tx_byte` | output | 8 | 输出字节 |

## 8.5 握手关系

当：

```text
tx_byte_valid = 1 且 tx_byte_ready = 1
```

表示一个字节成功送入 UART 发送链路。

---

# 9. `mig_stub`

## 9.1 模块功能

`mig_stub` 为仿真专用模块，用于替代真实 MIG IP。

## 9.2 参数说明

| 参数 | 默认值 | 说明 |
|---|---:|---|
| `ADDR_WIDTH` | `30` | app 地址宽度 |
| `DATA_WIDTH` | `64` | app 数据宽度 |
| `MASK_WIDTH` | `DATA_WIDTH/8` | 写掩码宽度 |
| `MEM_DEPTH` | `256` | 内部仿真 memory 深度 |

## 9.3 端口说明

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `clk` | input | 1 | 仿真工作时钟 |
| `rst` | input | 1 | 高有效复位 |
| `ui_clk` | output | 1 | 用户接口时钟 |
| `ui_clk_sync_rst` | output | 1 | 用户接口复位 |
| `init_calib_complete` | output | 1 | 初始化完成标志 |
| `app_addr` | input | `ADDR_WIDTH` | 地址 |
| `app_cmd` | input | 3 | 命令 |
| `app_en` | input | 1 | 命令有效 |
| `app_rdy` | output | 1 | 可接收命令 |
| `app_wdf_data` | input | `DATA_WIDTH` | 写数据 |
| `app_wdf_end` | input | 1 | 写结束 |
| `app_wdf_mask` | input | `MASK_WIDTH` | 写掩码 |
| `app_wdf_wren` | input | 1 | 写数据有效 |
| `app_wdf_rdy` | output | 1 | 可接收写数据 |
| `app_rd_data` | output | `DATA_WIDTH` | 读回数据 |
| `app_rd_data_end` | output | 1 | 读结束 |
| `app_rd_data_valid` | output | 1 | 读数据有效 |

---

# 10. `ddr3_htol_ctrl_top`

## 10.1 模块功能

仿真专用控制逻辑顶层。  
该模块用于在没有真实 MIG 的情况下，对完整控制逻辑链路进行联调。

## 10.2 端口说明

| 端口 | 方向 | 位宽 | 说明 |
|---|---|---:|---|
| `clk` | input | 1 | 仿真时钟 |
| `rst` | input | 1 | 高有效复位 |
| `rs485_rx` | input | 1 | UART 接收输入 |
| `rs485_tx` | output | 1 | UART 发送输出 |
| `rs485_de` | output | 1 | RS485 发送使能 |
| `rs485_re_n` | output | 1 | RS485 接收使能，低有效 |
| `led_init_done` | output | 1 | 两路 stub 初始化完成 |
| `led_busy` | output | 1 | 任一核心忙 |
| `led_error` | output | 1 | 任一核心错误 |

## 10.3 与正式顶层差异

| 项目 | `ddr3_htol_top` | `ddr3_htol_ctrl_top` |
|---|---|---|
| 是否用于综合 | 是 | 否 |
| DDR3 控制器 | 真实 MIG IP | `mig_stub` |
| DDR3 物理引脚 | 有 | 无 |
| 主要用途 | 正式工程 | 仿真联调 |

---

## 11. 模块之间的主要接口关系

```text
uart_top
  └── rx_byte_valid / rx_byte
        ↓
protocol_parser
  └── cmd_valid / cmd_ready / cmd_*
        ↓
command_dispatcher
  ├── chip0_*
  ├── chip1_*
  └── rsp_req_valid / rsp_req_ready / rsp_*
        ↓
response_builder
  └── tx_byte_valid / tx_byte_ready / tx_byte
        ↓
uart_top
```

`chip_test_core` 与 MIG 的关系：

```text
chip_test_core
  ├── app_addr
  ├── app_cmd
  ├── app_en
  ├── app_wdf_*
  └── app_rd_*
        ↓
MIG / mig_stub
```

---

## 12. 使用注意事项

1. `protocol_parser` 输出字段只有在 `cmd_valid = 1` 时才可被视为有效命令。
2. `command_dispatcher` 只有在 `mig_ready = 1` 时才接受新命令。
3. `chip_test_core` 的 `done` 是脉冲，不是保持电平。
4. `error_state` 是循环测试粘性状态，需通过 `clear` 清除。
5. `cycle_times` 在 `clear` 后清零。
6. `response_builder` 发送 `0x03` 明细时，会从对应芯片错误 FIFO 中逐条取数。
7. `ddr3_htol_ctrl_top` 仅用于仿真，不应替代正式综合顶层。
