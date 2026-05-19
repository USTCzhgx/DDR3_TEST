`timescale 1ns / 1ps

// Top-level integration for the DDR3 HTOL FPGA logic.
//
// Notes:
// 1. Replace mig_7series_0/mig_7series_1 with the real Vivado MIG module
//    names generated in this project.
// 2. This top assumes both MIG application interfaces are synchronous to the
//    same control clock. If the two MIG ui_clk domains are independent, add CDC
//    between command_dispatcher/response_builder and the second chip_test_core.
// 3. Lower-level modules are intentionally instantiated as project modules so
//    their interfaces are fixed by this top.

module ddr3_htol_top #(
    parameter [7:0]  BOARD_ID        = 8'h01,
    parameter integer UART_BAUD      = 115200,
    parameter integer CTRL_CLK_HZ    = 100_000_000,
    parameter integer MIG_ADDR_WIDTH = 30,
    parameter integer MIG_DATA_WIDTH = 64,
    parameter integer MIG_MASK_WIDTH = MIG_DATA_WIDTH / 8,
    parameter integer DDR3_ADDR_WIDTH = 16,
    parameter integer DDR3_BA_WIDTH   = 3,
    parameter integer DDR3_DQ_WIDTH   = 16,
    parameter integer DDR3_DQS_WIDTH  = 2,
    parameter integer ERROR_FIFO_DEPTH = 256
) (
    input  wire                         sys_clk_p,
    input  wire                         sys_clk_n,
    input  wire                         clk_ref_p,
    input  wire                         clk_ref_n,
    input  wire                         sys_rst_n,

    input  wire                         rs485_rx,
    output wire                         rs485_tx,
    output wire                         rs485_de,
    output wire                         rs485_re_n,

    output wire [DDR3_ADDR_WIDTH-1:0]   ddr3_0_addr,
    output wire [DDR3_BA_WIDTH-1:0]     ddr3_0_ba,
    output wire                         ddr3_0_ras_n,
    output wire                         ddr3_0_cas_n,
    output wire                         ddr3_0_we_n,
    output wire                         ddr3_0_reset_n,
    output wire [0:0]                   ddr3_0_ck_p,
    output wire [0:0]                   ddr3_0_ck_n,
    output wire [0:0]                   ddr3_0_cke,
    output wire [0:0]                   ddr3_0_cs_n,
    output wire [DDR3_DQS_WIDTH-1:0]    ddr3_0_dm,
    inout  wire [DDR3_DQ_WIDTH-1:0]     ddr3_0_dq,
    inout  wire [DDR3_DQS_WIDTH-1:0]    ddr3_0_dqs_p,
    inout  wire [DDR3_DQS_WIDTH-1:0]    ddr3_0_dqs_n,
    output wire [0:0]                   ddr3_0_odt,

    output wire [DDR3_ADDR_WIDTH-1:0]   ddr3_1_addr,
    output wire [DDR3_BA_WIDTH-1:0]     ddr3_1_ba,
    output wire                         ddr3_1_ras_n,
    output wire                         ddr3_1_cas_n,
    output wire                         ddr3_1_we_n,
    output wire                         ddr3_1_reset_n,
    output wire [0:0]                   ddr3_1_ck_p,
    output wire [0:0]                   ddr3_1_ck_n,
    output wire [0:0]                   ddr3_1_cke,
    output wire [0:0]                   ddr3_1_cs_n,
    output wire [DDR3_DQS_WIDTH-1:0]    ddr3_1_dm,
    inout  wire [DDR3_DQ_WIDTH-1:0]     ddr3_1_dq,
    inout  wire [DDR3_DQS_WIDTH-1:0]    ddr3_1_dqs_p,
    inout  wire [DDR3_DQS_WIDTH-1:0]    ddr3_1_dqs_n,
    output wire [0:0]                   ddr3_1_odt,

    output wire                         led_init_done,
    output wire                         led_busy,
    output wire                         led_error
);

    wire ctrl_clk;
    wire ctrl_rst;

    wire mig0_ui_clk;
    wire mig0_ui_clk_sync_rst;
    wire mig0_init_calib_complete;
    wire mig1_ui_clk;
    wire mig1_ui_clk_sync_rst;
    wire mig1_init_calib_complete;

    wire [MIG_ADDR_WIDTH-1:0] mig0_app_addr;
    wire [2:0]                mig0_app_cmd;
    wire                      mig0_app_en;
    wire                      mig0_app_rdy;
    wire [MIG_DATA_WIDTH-1:0] mig0_app_wdf_data;
    wire                      mig0_app_wdf_end;
    wire [MIG_MASK_WIDTH-1:0] mig0_app_wdf_mask;
    wire                      mig0_app_wdf_wren;
    wire                      mig0_app_wdf_rdy;
    wire [MIG_DATA_WIDTH-1:0] mig0_app_rd_data;
    wire                      mig0_app_rd_data_end;
    wire                      mig0_app_rd_data_valid;

    wire [MIG_ADDR_WIDTH-1:0] mig1_app_addr;
    wire [2:0]                mig1_app_cmd;
    wire                      mig1_app_en;
    wire                      mig1_app_rdy;
    wire [MIG_DATA_WIDTH-1:0] mig1_app_wdf_data;
    wire                      mig1_app_wdf_end;
    wire [MIG_MASK_WIDTH-1:0] mig1_app_wdf_mask;
    wire                      mig1_app_wdf_wren;
    wire                      mig1_app_wdf_rdy;
    wire [MIG_DATA_WIDTH-1:0] mig1_app_rd_data;
    wire                      mig1_app_rd_data_end;
    wire                      mig1_app_rd_data_valid;

    wire                      rx_byte_valid;
    wire [7:0]                rx_byte;
    wire                      tx_byte_valid;
    wire                      tx_byte_ready;
    wire [7:0]                tx_byte;
    wire                      uart_tx_en;
    wire                      uart_tx_busy;

    wire                      cmd_valid;
    wire                      cmd_ready;
    wire [7:0]                cmd_flag;
    wire [7:0]                cmd_chip;
    wire [7:0]                cmd_code;
    wire [31:0]               cmd_addr;
    wire [31:0]               cmd_len;
    wire [31:0]               cmd_pattern;
    wire [31:0]               cmd_times;
    wire [7:0]                cmd_cksm;

    wire                      rsp_req_valid;
    wire                      rsp_req_ready;
    wire [7:0]                rsp_flag;
    wire [7:0]                rsp_chip;
    wire [7:0]                rsp_cmd;
    wire [31:0]               rsp_error_byte_num;
    wire [63:0]               rsp_cycle_times;
    wire [7:0]                rsp_state;
    wire                      rsp_has_error_detail;
    wire [39:0]               rsp_error_detail;
    wire                      rsp_error_detail_valid;
    wire                      rsp_error_detail_ready;

    wire                      chip0_start;
    wire                      chip0_clear;
    wire [7:0]                chip0_cmd;
    wire [31:0]               chip0_addr;
    wire [31:0]               chip0_len;
    wire [31:0]               chip0_pattern;
    wire [31:0]               chip0_times;
    wire                      chip0_done;
    wire                      chip0_busy;
    wire                      chip0_error_state;
    wire [63:0]               chip0_cycle_times;
    wire [31:0]               chip0_error_byte_num;
    wire                      chip0_error_detail_valid;
    wire [39:0]               chip0_error_detail;
    wire                      chip0_error_detail_ready;

    wire                      chip1_start;
    wire                      chip1_clear;
    wire [7:0]                chip1_cmd;
    wire [31:0]               chip1_addr;
    wire [31:0]               chip1_len;
    wire [31:0]               chip1_pattern;
    wire [31:0]               chip1_times;
    wire                      chip1_done;
    wire                      chip1_busy;
    wire                      chip1_error_state;
    wire [63:0]               chip1_cycle_times;
    wire [31:0]               chip1_error_byte_num;
    wire                      chip1_error_detail_valid;
    wire [39:0]               chip1_error_detail;
    wire                      chip1_error_detail_ready;

    assign ctrl_clk = mig0_ui_clk;
    assign ctrl_rst = mig0_ui_clk_sync_rst | ~sys_rst_n;

    assign led_init_done = mig0_init_calib_complete & mig1_init_calib_complete;
    assign led_busy = chip0_busy | chip1_busy;
    assign led_error = chip0_error_state | chip1_error_state;

    // Bridge the internal byte-stream handshake to the existing UART block.
    // uart_tx_en is a one-cycle launch pulse; RS485 switches to transmit while
    // that byte is being accepted or while the UART is still busy sending it.
    assign uart_tx_en = tx_byte_valid & tx_byte_ready;
    assign tx_byte_ready = ~uart_tx_busy;
    assign rs485_de = uart_tx_busy | uart_tx_en;
    assign rs485_re_n = uart_tx_busy | uart_tx_en;

    assign rsp_error_detail_valid = (rsp_chip == 8'h02) ? chip1_error_detail_valid :
                                                         chip0_error_detail_valid;
    assign rsp_error_detail = (rsp_chip == 8'h02) ? chip1_error_detail :
                                                    chip0_error_detail;
    assign chip0_error_detail_ready = rsp_error_detail_ready & (rsp_chip != 8'h02);
    assign chip1_error_detail_ready = rsp_error_detail_ready & (rsp_chip == 8'h02);

    // ---------------------------------------------------------------------
    // MIG controller for DDR3 chip 0
    // Owns the first DDR3 device and exposes its native application interface
    // to chip_test_core_0.
    // ---------------------------------------------------------------------
    mig_7series_0 u_mig_ddr3_0 (
        .ddr3_addr                      (ddr3_0_addr),
        .ddr3_ba                        (ddr3_0_ba),
        .ddr3_cas_n                     (ddr3_0_cas_n),
        .ddr3_ck_n                      (ddr3_0_ck_n),
        .ddr3_ck_p                      (ddr3_0_ck_p),
        .ddr3_cke                       (ddr3_0_cke),
        .ddr3_ras_n                     (ddr3_0_ras_n),
        .ddr3_reset_n                   (ddr3_0_reset_n),
        .ddr3_we_n                      (ddr3_0_we_n),
        .ddr3_dq                        (ddr3_0_dq),
        .ddr3_dqs_n                     (ddr3_0_dqs_n),
        .ddr3_dqs_p                     (ddr3_0_dqs_p),
        .ddr3_cs_n                      (ddr3_0_cs_n),
        .ddr3_dm                        (ddr3_0_dm),
        .ddr3_odt                       (ddr3_0_odt),
        .app_addr                       (mig0_app_addr),
        .app_cmd                        (mig0_app_cmd),
        .app_en                         (mig0_app_en),
        .app_wdf_data                   (mig0_app_wdf_data),
        .app_wdf_end                    (mig0_app_wdf_end),
        .app_wdf_wren                   (mig0_app_wdf_wren),
        .app_rd_data                    (mig0_app_rd_data),
        .app_rd_data_end                (mig0_app_rd_data_end),
        .app_rd_data_valid              (mig0_app_rd_data_valid),
        .app_rdy                        (mig0_app_rdy),
        .app_wdf_rdy                    (mig0_app_wdf_rdy),
        .app_sr_req                     (1'b0),
        .app_ref_req                    (1'b0),
        .app_zq_req                     (1'b0),
        .app_sr_active                  (),
        .app_ref_ack                    (),
        .app_zq_ack                     (),
        .app_wdf_mask                   (mig0_app_wdf_mask),
        .ui_clk                         (mig0_ui_clk),
        .ui_clk_sync_rst                (mig0_ui_clk_sync_rst),
        .init_calib_complete            (mig0_init_calib_complete),
        .sys_clk_p                      (sys_clk_p),
        .sys_clk_n                      (sys_clk_n),
        .clk_ref_p                      (clk_ref_p),
        .clk_ref_n                      (clk_ref_n),
        .sys_rst                        (~sys_rst_n)
    );

    // ---------------------------------------------------------------------
    // MIG controller for DDR3 chip 1
    // Owns the second DDR3 device and exposes its native application interface
    // to chip_test_core_1.
    // ---------------------------------------------------------------------
    mig_7series_1 u_mig_ddr3_1 (
        .ddr3_addr                      (ddr3_1_addr),
        .ddr3_ba                        (ddr3_1_ba),
        .ddr3_cas_n                     (ddr3_1_cas_n),
        .ddr3_ck_n                      (ddr3_1_ck_n),
        .ddr3_ck_p                      (ddr3_1_ck_p),
        .ddr3_cke                       (ddr3_1_cke),
        .ddr3_ras_n                     (ddr3_1_ras_n),
        .ddr3_reset_n                   (ddr3_1_reset_n),
        .ddr3_we_n                      (ddr3_1_we_n),
        .ddr3_dq                        (ddr3_1_dq),
        .ddr3_dqs_n                     (ddr3_1_dqs_n),
        .ddr3_dqs_p                     (ddr3_1_dqs_p),
        .ddr3_cs_n                      (ddr3_1_cs_n),
        .ddr3_dm                        (ddr3_1_dm),
        .ddr3_odt                       (ddr3_1_odt),
        .app_addr                       (mig1_app_addr),
        .app_cmd                        (mig1_app_cmd),
        .app_en                         (mig1_app_en),
        .app_wdf_data                   (mig1_app_wdf_data),
        .app_wdf_end                    (mig1_app_wdf_end),
        .app_wdf_wren                   (mig1_app_wdf_wren),
        .app_rd_data                    (mig1_app_rd_data),
        .app_rd_data_end                (mig1_app_rd_data_end),
        .app_rd_data_valid              (mig1_app_rd_data_valid),
        .app_rdy                        (mig1_app_rdy),
        .app_wdf_rdy                    (mig1_app_wdf_rdy),
        .app_sr_req                     (1'b0),
        .app_ref_req                    (1'b0),
        .app_zq_req                     (1'b0),
        .app_sr_active                  (),
        .app_ref_ack                    (),
        .app_zq_ack                     (),
        .app_wdf_mask                   (mig1_app_wdf_mask),
        .ui_clk                         (mig1_ui_clk),
        .ui_clk_sync_rst                (mig1_ui_clk_sync_rst),
        .init_calib_complete            (mig1_init_calib_complete),
        .sys_clk_p                      (sys_clk_p),
        .sys_clk_n                      (sys_clk_n),
        .clk_ref_p                      (clk_ref_p),
        .clk_ref_n                      (clk_ref_n),
        .sys_rst                        (~sys_rst_n)
    );

    // ---------------------------------------------------------------------
    // UART physical layer
    // Reuses the existing UART RX/TX implementation. The byte-oriented stream
    // above it is adapted by the small handshake bridge near the assignments.
    // ---------------------------------------------------------------------
    uart_top #(
        .CLK_FREQ                       (CTRL_CLK_HZ),
        .UART_BPS                       (UART_BAUD)
    ) u_uart_top (
        .clk                            (ctrl_clk),
        .rst_n                          (~ctrl_rst),
        .uart_rxd                       (rs485_rx),
        .uart_rx_done                   (rx_byte_valid),
        .uart_rx_data                   (rx_byte),
        .uart_tx_en                     (uart_tx_en),
        .uart_tx_data                   (tx_byte),
        .uart_txd                       (rs485_tx),
        .uart_tx_busy                   (uart_tx_busy)
    );

    // ---------------------------------------------------------------------
    // Protocol parser
    // Converts incoming UART bytes into decoded command fields after checking
    // frame structure and board addressing.
    // ---------------------------------------------------------------------
    protocol_parser #(
        .BOARD_ID                       (BOARD_ID)
    ) u_protocol_parser (
        .clk                            (ctrl_clk),
        .rst                            (ctrl_rst),
        .rx_byte_valid                  (rx_byte_valid),
        .rx_byte                        (rx_byte),
        .cmd_valid                      (cmd_valid),
        .cmd_ready                      (cmd_ready),
        .cmd_flag                       (cmd_flag),
        .cmd_chip                       (cmd_chip),
        .cmd_code                       (cmd_code),
        .cmd_addr                       (cmd_addr),
        .cmd_len                        (cmd_len),
        .cmd_pattern                    (cmd_pattern),
        .cmd_times                      (cmd_times),
        .cmd_cksm                       (cmd_cksm)
    );

    // ---------------------------------------------------------------------
    // Command dispatcher
    // Starts one or both test cores, handles chip selection, aggregates status,
    // and raises response requests for commands that require replies.
    // ---------------------------------------------------------------------
    command_dispatcher u_command_dispatcher (
        .clk                            (ctrl_clk),
        .rst                            (ctrl_rst),
        .cmd_valid                      (cmd_valid),
        .cmd_ready                      (cmd_ready),
        .cmd_flag                       (cmd_flag),
        .cmd_chip                       (cmd_chip),
        .cmd_code                       (cmd_code),
        .cmd_addr                       (cmd_addr),
        .cmd_len                        (cmd_len),
        .cmd_pattern                    (cmd_pattern),
        .cmd_times                      (cmd_times),
        .cmd_cksm                       (cmd_cksm),
        .mig_ready                      (led_init_done),
        .chip0_start                    (chip0_start),
        .chip0_clear                    (chip0_clear),
        .chip0_cmd                      (chip0_cmd),
        .chip0_addr                     (chip0_addr),
        .chip0_len                      (chip0_len),
        .chip0_pattern                  (chip0_pattern),
        .chip0_times                    (chip0_times),
        .chip0_done                     (chip0_done),
        .chip0_busy                     (chip0_busy),
        .chip0_error_state              (chip0_error_state),
        .chip0_cycle_times              (chip0_cycle_times),
        .chip0_error_byte_num           (chip0_error_byte_num),
        .chip1_start                    (chip1_start),
        .chip1_clear                    (chip1_clear),
        .chip1_cmd                      (chip1_cmd),
        .chip1_addr                     (chip1_addr),
        .chip1_len                      (chip1_len),
        .chip1_pattern                  (chip1_pattern),
        .chip1_times                    (chip1_times),
        .chip1_done                     (chip1_done),
        .chip1_busy                     (chip1_busy),
        .chip1_error_state              (chip1_error_state),
        .chip1_cycle_times              (chip1_cycle_times),
        .chip1_error_byte_num           (chip1_error_byte_num),
        .rsp_req_valid                  (rsp_req_valid),
        .rsp_req_ready                  (rsp_req_ready),
        .rsp_flag                       (rsp_flag),
        .rsp_chip                       (rsp_chip),
        .rsp_cmd                        (rsp_cmd),
        .rsp_error_byte_num             (rsp_error_byte_num),
        .rsp_cycle_times                (rsp_cycle_times),
        .rsp_state                      (rsp_state),
        .rsp_has_error_detail           (rsp_has_error_detail)
    );

    // ---------------------------------------------------------------------
    // Test core for DDR3 chip 0
    // Executes write/read/loop test commands through MIG0 and records local
    // error state, cycle count, and error-detail FIFO contents.
    // ---------------------------------------------------------------------
    chip_test_core #(
        .MIG_ADDR_WIDTH                 (MIG_ADDR_WIDTH),
        .MIG_DATA_WIDTH                 (MIG_DATA_WIDTH),
        .ERROR_FIFO_DEPTH               (ERROR_FIFO_DEPTH)
    ) u_chip_test_core_0 (
        .clk                            (ctrl_clk),
        .rst                            (ctrl_rst),
        .init_calib_complete            (mig0_init_calib_complete),
        .start                          (chip0_start),
        .clear                          (chip0_clear),
        .cmd                            (chip0_cmd),
        .addr                           (chip0_addr),
        .len                            (chip0_len),
        .pattern                        (chip0_pattern),
        .times                          (chip0_times),
        .done                           (chip0_done),
        .busy                           (chip0_busy),
        .error_state                    (chip0_error_state),
        .cycle_times                    (chip0_cycle_times),
        .error_byte_num                 (chip0_error_byte_num),
        .error_detail_valid             (chip0_error_detail_valid),
        .error_detail                   (chip0_error_detail),
        .error_detail_ready             (chip0_error_detail_ready),
        .app_addr                       (mig0_app_addr),
        .app_cmd                        (mig0_app_cmd),
        .app_en                         (mig0_app_en),
        .app_rdy                        (mig0_app_rdy),
        .app_wdf_data                   (mig0_app_wdf_data),
        .app_wdf_end                    (mig0_app_wdf_end),
        .app_wdf_mask                   (mig0_app_wdf_mask),
        .app_wdf_wren                   (mig0_app_wdf_wren),
        .app_wdf_rdy                    (mig0_app_wdf_rdy),
        .app_rd_data                    (mig0_app_rd_data),
        .app_rd_data_end                (mig0_app_rd_data_end),
        .app_rd_data_valid              (mig0_app_rd_data_valid)
    );

    // ---------------------------------------------------------------------
    // Test core for DDR3 chip 1
    // Executes write/read/loop test commands through MIG1 and records local
    // error state, cycle count, and error-detail FIFO contents.
    // ---------------------------------------------------------------------
    chip_test_core #(
        .MIG_ADDR_WIDTH                 (MIG_ADDR_WIDTH),
        .MIG_DATA_WIDTH                 (MIG_DATA_WIDTH),
        .ERROR_FIFO_DEPTH               (ERROR_FIFO_DEPTH)
    ) u_chip_test_core_1 (
        .clk                            (ctrl_clk),
        .rst                            (ctrl_rst),
        .init_calib_complete            (mig1_init_calib_complete),
        .start                          (chip1_start),
        .clear                          (chip1_clear),
        .cmd                            (chip1_cmd),
        .addr                           (chip1_addr),
        .len                            (chip1_len),
        .pattern                        (chip1_pattern),
        .times                          (chip1_times),
        .done                           (chip1_done),
        .busy                           (chip1_busy),
        .error_state                    (chip1_error_state),
        .cycle_times                    (chip1_cycle_times),
        .error_byte_num                 (chip1_error_byte_num),
        .error_detail_valid             (chip1_error_detail_valid),
        .error_detail                   (chip1_error_detail),
        .error_detail_ready             (chip1_error_detail_ready),
        .app_addr                       (mig1_app_addr),
        .app_cmd                        (mig1_app_cmd),
        .app_en                         (mig1_app_en),
        .app_rdy                        (mig1_app_rdy),
        .app_wdf_data                   (mig1_app_wdf_data),
        .app_wdf_end                    (mig1_app_wdf_end),
        .app_wdf_mask                   (mig1_app_wdf_mask),
        .app_wdf_wren                   (mig1_app_wdf_wren),
        .app_wdf_rdy                    (mig1_app_wdf_rdy),
        .app_rd_data                    (mig1_app_rd_data),
        .app_rd_data_end                (mig1_app_rd_data_end),
        .app_rd_data_valid              (mig1_app_rd_data_valid)
    );

    // ---------------------------------------------------------------------
    // Response builder
    // Serializes protocol replies back into UART bytes, including optional
    // read-compare error detail payloads.
    // ---------------------------------------------------------------------
    response_builder u_response_builder (
        .clk                            (ctrl_clk),
        .rst                            (ctrl_rst),
        .rsp_req_valid                  (rsp_req_valid),
        .rsp_req_ready                  (rsp_req_ready),
        .rsp_flag                       (rsp_flag),
        .rsp_chip                       (rsp_chip),
        .rsp_cmd                        (rsp_cmd),
        .rsp_error_byte_num             (rsp_error_byte_num),
        .rsp_cycle_times                (rsp_cycle_times),
        .rsp_state                      (rsp_state),
        .rsp_has_error_detail           (rsp_has_error_detail),
        .error_detail_valid             (rsp_error_detail_valid),
        .error_detail                   (rsp_error_detail),
        .error_detail_ready             (rsp_error_detail_ready),
        .tx_byte_valid                  (tx_byte_valid),
        .tx_byte_ready                  (tx_byte_ready),
        .tx_byte                        (tx_byte)
    );

endmodule
