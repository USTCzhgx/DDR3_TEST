`timescale 1ns/1ps
module mig_7series_0(
    output [15:0] ddr3_addr, output [2:0] ddr3_ba, output ddr3_cas_n,
    output [0:0] ddr3_ck_n, output [0:0] ddr3_ck_p, output [0:0] ddr3_cke,
    output ddr3_ras_n, output ddr3_reset_n, output ddr3_we_n,
    inout [15:0] ddr3_dq, inout [1:0] ddr3_dqs_n, inout [1:0] ddr3_dqs_p,
    output init_calib_complete, output [0:0] ddr3_cs_n, output [1:0] ddr3_dm, output [0:0] ddr3_odt,
    input [29:0] app_addr, input [2:0] app_cmd, input app_en,
    input [63:0] app_wdf_data, input app_wdf_end, input app_wdf_wren,
    output [63:0] app_rd_data, output app_rd_data_end, output app_rd_data_valid,
    output app_rdy, output app_wdf_rdy, input app_sr_req, input app_ref_req, input app_zq_req,
    output app_sr_active, output app_ref_ack, output app_zq_ack,
    output ui_clk, output ui_clk_sync_rst, input [7:0] app_wdf_mask,
    input sys_clk_p, input sys_clk_n, input clk_ref_p, input clk_ref_n, input sys_rst
);
    assign ddr3_addr = 16'd0; assign ddr3_ba = 3'd0; assign ddr3_cas_n = 1'b1;
    assign ddr3_ck_n = 1'b0; assign ddr3_ck_p = 1'b1; assign ddr3_cke = 1'b0;
    assign ddr3_ras_n = 1'b1; assign ddr3_reset_n = 1'b0; assign ddr3_we_n = 1'b1;
    assign init_calib_complete = 1'b1; assign ddr3_cs_n = 1'b1; assign ddr3_dm = 2'd0; assign ddr3_odt = 1'b0;
    assign app_rd_data = 64'd0; assign app_rd_data_end = 1'b0; assign app_rd_data_valid = 1'b0;
    assign app_rdy = 1'b1; assign app_wdf_rdy = 1'b1; assign app_sr_active = 1'b0; assign app_ref_ack = 1'b0; assign app_zq_ack = 1'b0;
    assign ui_clk = sys_clk_p; assign ui_clk_sync_rst = sys_rst;
endmodule
module mig_7series_1(
    output [15:0] ddr3_addr, output [2:0] ddr3_ba, output ddr3_cas_n,
    output [0:0] ddr3_ck_n, output [0:0] ddr3_ck_p, output [0:0] ddr3_cke,
    output ddr3_ras_n, output ddr3_reset_n, output ddr3_we_n,
    inout [15:0] ddr3_dq, inout [1:0] ddr3_dqs_n, inout [1:0] ddr3_dqs_p,
    output init_calib_complete, output [0:0] ddr3_cs_n, output [1:0] ddr3_dm, output [0:0] ddr3_odt,
    input [29:0] app_addr, input [2:0] app_cmd, input app_en,
    input [63:0] app_wdf_data, input app_wdf_end, input app_wdf_wren,
    output [63:0] app_rd_data, output app_rd_data_end, output app_rd_data_valid,
    output app_rdy, output app_wdf_rdy, input app_sr_req, input app_ref_req, input app_zq_req,
    output app_sr_active, output app_ref_ack, output app_zq_ack,
    output ui_clk, output ui_clk_sync_rst, input [7:0] app_wdf_mask,
    input sys_clk_p, input sys_clk_n, input clk_ref_p, input clk_ref_n, input sys_rst
);
    mig_7series_0 u_same(.ddr3_addr(ddr3_addr), .ddr3_ba(ddr3_ba), .ddr3_cas_n(ddr3_cas_n), .ddr3_ck_n(ddr3_ck_n), .ddr3_ck_p(ddr3_ck_p), .ddr3_cke(ddr3_cke), .ddr3_ras_n(ddr3_ras_n), .ddr3_reset_n(ddr3_reset_n), .ddr3_we_n(ddr3_we_n), .ddr3_dq(ddr3_dq), .ddr3_dqs_n(ddr3_dqs_n), .ddr3_dqs_p(ddr3_dqs_p), .init_calib_complete(init_calib_complete), .ddr3_cs_n(ddr3_cs_n), .ddr3_dm(ddr3_dm), .ddr3_odt(ddr3_odt), .app_addr(app_addr), .app_cmd(app_cmd), .app_en(app_en), .app_wdf_data(app_wdf_data), .app_wdf_end(app_wdf_end), .app_wdf_wren(app_wdf_wren), .app_rd_data(app_rd_data), .app_rd_data_end(app_rd_data_end), .app_rd_data_valid(app_rd_data_valid), .app_rdy(app_rdy), .app_wdf_rdy(app_wdf_rdy), .app_sr_req(app_sr_req), .app_ref_req(app_ref_req), .app_zq_req(app_zq_req), .app_sr_active(app_sr_active), .app_ref_ack(app_ref_ack), .app_zq_ack(app_zq_ack), .ui_clk(ui_clk), .ui_clk_sync_rst(ui_clk_sync_rst), .app_wdf_mask(app_wdf_mask), .sys_clk_p(sys_clk_p), .sys_clk_n(sys_clk_n), .clk_ref_p(clk_ref_p), .clk_ref_n(clk_ref_n), .sys_rst(sys_rst));
endmodule
