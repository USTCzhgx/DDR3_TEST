`timescale 1ns/1ps

module ddr3_native_compile_stub (
    input  wire         sys_rst,
    input  wire         c0_sys_clk_p,
    input  wire         c0_sys_clk_n,
    output wire [15:0]  c0_ddr3_addr,
    output wire [2:0]   c0_ddr3_ba,
    output wire         c0_ddr3_ras_n,
    output wire         c0_ddr3_cas_n,
    output wire         c0_ddr3_we_n,
    output wire [0:0]   c0_ddr3_cke,
    output wire [0:0]   c0_ddr3_odt,
    output wire [0:0]   c0_ddr3_cs_n,
    output wire [0:0]   c0_ddr3_ck_p,
    output wire [0:0]   c0_ddr3_ck_n,
    output wire         c0_ddr3_reset_n,
    output wire [9:0]   c0_ddr3_dm,
    inout  wire [79:0]  c0_ddr3_dq,
    inout  wire [9:0]   c0_ddr3_dqs_p,
    inout  wire [9:0]   c0_ddr3_dqs_n,
    output wire         c0_init_calib_complete,
    output wire         c0_ddr3_ui_clk,
    output wire         c0_ddr3_ui_clk_sync_rst,
    output wire         dbg_clk,
    input  wire [28:0]  c0_ddr3_app_addr,
    input  wire [2:0]   c0_ddr3_app_cmd,
    input  wire         c0_ddr3_app_en,
    input  wire         c0_ddr3_app_hi_pri,
    input  wire [639:0] c0_ddr3_app_wdf_data,
    input  wire         c0_ddr3_app_wdf_end,
    input  wire [79:0]  c0_ddr3_app_wdf_mask,
    input  wire         c0_ddr3_app_wdf_wren,
    output wire [639:0] c0_ddr3_app_rd_data,
    output wire         c0_ddr3_app_rd_data_end,
    output wire         c0_ddr3_app_rd_data_valid,
    output wire         c0_ddr3_app_rdy,
    output wire         c0_ddr3_app_wdf_rdy,
    output wire [511:0] dbg_bus
);
    assign c0_ddr3_addr = 16'd0;
    assign c0_ddr3_ba = 3'd0;
    assign c0_ddr3_ras_n = 1'b1;
    assign c0_ddr3_cas_n = 1'b1;
    assign c0_ddr3_we_n = 1'b1;
    assign c0_ddr3_cke = 1'b0;
    assign c0_ddr3_odt = 1'b0;
    assign c0_ddr3_cs_n = 1'b1;
    assign c0_ddr3_ck_p = 1'b1;
    assign c0_ddr3_ck_n = 1'b0;
    assign c0_ddr3_reset_n = 1'b0;
    assign c0_ddr3_dm = 10'd0;
    assign c0_init_calib_complete = ~sys_rst;
    assign c0_ddr3_ui_clk = c0_sys_clk_p;
    assign c0_ddr3_ui_clk_sync_rst = sys_rst;
    assign dbg_clk = c0_sys_clk_p;
    assign c0_ddr3_app_rd_data = 640'd0;
    assign c0_ddr3_app_rd_data_end = 1'b0;
    assign c0_ddr3_app_rd_data_valid = 1'b0;
    assign c0_ddr3_app_rdy = 1'b1;
    assign c0_ddr3_app_wdf_rdy = 1'b1;
    assign dbg_bus = 512'd0;
endmodule

module ddr3_0 (
    input  wire         sys_rst,
    input  wire         c0_sys_clk_p,
    input  wire         c0_sys_clk_n,
    output wire [15:0]  c0_ddr3_addr,
    output wire [2:0]   c0_ddr3_ba,
    output wire         c0_ddr3_ras_n,
    output wire         c0_ddr3_cas_n,
    output wire         c0_ddr3_we_n,
    output wire [0:0]   c0_ddr3_cke,
    output wire [0:0]   c0_ddr3_odt,
    output wire [0:0]   c0_ddr3_cs_n,
    output wire [0:0]   c0_ddr3_ck_p,
    output wire [0:0]   c0_ddr3_ck_n,
    output wire         c0_ddr3_reset_n,
    output wire [9:0]   c0_ddr3_dm,
    inout  wire [79:0]  c0_ddr3_dq,
    inout  wire [9:0]   c0_ddr3_dqs_p,
    inout  wire [9:0]   c0_ddr3_dqs_n,
    output wire         c0_init_calib_complete,
    output wire         c0_ddr3_ui_clk,
    output wire         c0_ddr3_ui_clk_sync_rst,
    output wire         dbg_clk,
    input  wire [28:0]  c0_ddr3_app_addr,
    input  wire [2:0]   c0_ddr3_app_cmd,
    input  wire         c0_ddr3_app_en,
    input  wire         c0_ddr3_app_hi_pri,
    input  wire [639:0] c0_ddr3_app_wdf_data,
    input  wire         c0_ddr3_app_wdf_end,
    input  wire [79:0]  c0_ddr3_app_wdf_mask,
    input  wire         c0_ddr3_app_wdf_wren,
    output wire [639:0] c0_ddr3_app_rd_data,
    output wire         c0_ddr3_app_rd_data_end,
    output wire         c0_ddr3_app_rd_data_valid,
    output wire         c0_ddr3_app_rdy,
    output wire         c0_ddr3_app_wdf_rdy,
    output wire [511:0] dbg_bus
);
    ddr3_native_compile_stub u_stub (
        .sys_rst(sys_rst),
        .c0_sys_clk_p(c0_sys_clk_p),
        .c0_sys_clk_n(c0_sys_clk_n),
        .c0_ddr3_addr(c0_ddr3_addr),
        .c0_ddr3_ba(c0_ddr3_ba),
        .c0_ddr3_ras_n(c0_ddr3_ras_n),
        .c0_ddr3_cas_n(c0_ddr3_cas_n),
        .c0_ddr3_we_n(c0_ddr3_we_n),
        .c0_ddr3_cke(c0_ddr3_cke),
        .c0_ddr3_odt(c0_ddr3_odt),
        .c0_ddr3_cs_n(c0_ddr3_cs_n),
        .c0_ddr3_ck_p(c0_ddr3_ck_p),
        .c0_ddr3_ck_n(c0_ddr3_ck_n),
        .c0_ddr3_reset_n(c0_ddr3_reset_n),
        .c0_ddr3_dm(c0_ddr3_dm),
        .c0_ddr3_dq(c0_ddr3_dq),
        .c0_ddr3_dqs_p(c0_ddr3_dqs_p),
        .c0_ddr3_dqs_n(c0_ddr3_dqs_n),
        .c0_init_calib_complete(c0_init_calib_complete),
        .c0_ddr3_ui_clk(c0_ddr3_ui_clk),
        .c0_ddr3_ui_clk_sync_rst(c0_ddr3_ui_clk_sync_rst),
        .dbg_clk(dbg_clk),
        .c0_ddr3_app_addr(c0_ddr3_app_addr),
        .c0_ddr3_app_cmd(c0_ddr3_app_cmd),
        .c0_ddr3_app_en(c0_ddr3_app_en),
        .c0_ddr3_app_hi_pri(c0_ddr3_app_hi_pri),
        .c0_ddr3_app_wdf_data(c0_ddr3_app_wdf_data),
        .c0_ddr3_app_wdf_end(c0_ddr3_app_wdf_end),
        .c0_ddr3_app_wdf_mask(c0_ddr3_app_wdf_mask),
        .c0_ddr3_app_wdf_wren(c0_ddr3_app_wdf_wren),
        .c0_ddr3_app_rd_data(c0_ddr3_app_rd_data),
        .c0_ddr3_app_rd_data_end(c0_ddr3_app_rd_data_end),
        .c0_ddr3_app_rd_data_valid(c0_ddr3_app_rd_data_valid),
        .c0_ddr3_app_rdy(c0_ddr3_app_rdy),
        .c0_ddr3_app_wdf_rdy(c0_ddr3_app_wdf_rdy),
        .dbg_bus(dbg_bus)
    );
endmodule

module ddr3_1 (
    input  wire         sys_rst,
    input  wire         c0_sys_clk_p,
    input  wire         c0_sys_clk_n,
    output wire [15:0]  c0_ddr3_addr,
    output wire [2:0]   c0_ddr3_ba,
    output wire         c0_ddr3_ras_n,
    output wire         c0_ddr3_cas_n,
    output wire         c0_ddr3_we_n,
    output wire [0:0]   c0_ddr3_cke,
    output wire [0:0]   c0_ddr3_odt,
    output wire [0:0]   c0_ddr3_cs_n,
    output wire [0:0]   c0_ddr3_ck_p,
    output wire [0:0]   c0_ddr3_ck_n,
    output wire         c0_ddr3_reset_n,
    output wire [9:0]   c0_ddr3_dm,
    inout  wire [79:0]  c0_ddr3_dq,
    inout  wire [9:0]   c0_ddr3_dqs_p,
    inout  wire [9:0]   c0_ddr3_dqs_n,
    output wire         c0_init_calib_complete,
    output wire         c0_ddr3_ui_clk,
    output wire         c0_ddr3_ui_clk_sync_rst,
    output wire         dbg_clk,
    input  wire [28:0]  c0_ddr3_app_addr,
    input  wire [2:0]   c0_ddr3_app_cmd,
    input  wire         c0_ddr3_app_en,
    input  wire         c0_ddr3_app_hi_pri,
    input  wire [639:0] c0_ddr3_app_wdf_data,
    input  wire         c0_ddr3_app_wdf_end,
    input  wire [79:0]  c0_ddr3_app_wdf_mask,
    input  wire         c0_ddr3_app_wdf_wren,
    output wire [639:0] c0_ddr3_app_rd_data,
    output wire         c0_ddr3_app_rd_data_end,
    output wire         c0_ddr3_app_rd_data_valid,
    output wire         c0_ddr3_app_rdy,
    output wire         c0_ddr3_app_wdf_rdy,
    output wire [511:0] dbg_bus
);
    ddr3_0 u_same (
        .sys_rst(sys_rst),
        .c0_sys_clk_p(c0_sys_clk_p),
        .c0_sys_clk_n(c0_sys_clk_n),
        .c0_ddr3_addr(c0_ddr3_addr),
        .c0_ddr3_ba(c0_ddr3_ba),
        .c0_ddr3_ras_n(c0_ddr3_ras_n),
        .c0_ddr3_cas_n(c0_ddr3_cas_n),
        .c0_ddr3_we_n(c0_ddr3_we_n),
        .c0_ddr3_cke(c0_ddr3_cke),
        .c0_ddr3_odt(c0_ddr3_odt),
        .c0_ddr3_cs_n(c0_ddr3_cs_n),
        .c0_ddr3_ck_p(c0_ddr3_ck_p),
        .c0_ddr3_ck_n(c0_ddr3_ck_n),
        .c0_ddr3_reset_n(c0_ddr3_reset_n),
        .c0_ddr3_dm(c0_ddr3_dm),
        .c0_ddr3_dq(c0_ddr3_dq),
        .c0_ddr3_dqs_p(c0_ddr3_dqs_p),
        .c0_ddr3_dqs_n(c0_ddr3_dqs_n),
        .c0_init_calib_complete(c0_init_calib_complete),
        .c0_ddr3_ui_clk(c0_ddr3_ui_clk),
        .c0_ddr3_ui_clk_sync_rst(c0_ddr3_ui_clk_sync_rst),
        .dbg_clk(dbg_clk),
        .c0_ddr3_app_addr(c0_ddr3_app_addr),
        .c0_ddr3_app_cmd(c0_ddr3_app_cmd),
        .c0_ddr3_app_en(c0_ddr3_app_en),
        .c0_ddr3_app_hi_pri(c0_ddr3_app_hi_pri),
        .c0_ddr3_app_wdf_data(c0_ddr3_app_wdf_data),
        .c0_ddr3_app_wdf_end(c0_ddr3_app_wdf_end),
        .c0_ddr3_app_wdf_mask(c0_ddr3_app_wdf_mask),
        .c0_ddr3_app_wdf_wren(c0_ddr3_app_wdf_wren),
        .c0_ddr3_app_rd_data(c0_ddr3_app_rd_data),
        .c0_ddr3_app_rd_data_end(c0_ddr3_app_rd_data_end),
        .c0_ddr3_app_rd_data_valid(c0_ddr3_app_rd_data_valid),
        .c0_ddr3_app_rdy(c0_ddr3_app_rdy),
        .c0_ddr3_app_wdf_rdy(c0_ddr3_app_wdf_rdy),
        .dbg_bus(dbg_bus)
    );
endmodule
