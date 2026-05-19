`timescale 1ns / 1ps

module mig_stub #(
    parameter integer ADDR_WIDTH = 28,
    parameter integer DATA_WIDTH = 128,
    parameter integer MASK_WIDTH = DATA_WIDTH / 8,
    parameter integer MEM_DEPTH  = 256
) (
    input  wire                         clk,
    input  wire                         rst,
    output wire                         ui_clk,
    output wire                         ui_clk_sync_rst,
    output reg                          init_calib_complete,
    input  wire [ADDR_WIDTH-1:0]        app_addr,
    input  wire [2:0]                   app_cmd,
    input  wire                         app_en,
    output reg                          app_rdy,
    input  wire [DATA_WIDTH-1:0]        app_wdf_data,
    input  wire                         app_wdf_end,
    input  wire [MASK_WIDTH-1:0]        app_wdf_mask,
    input  wire                         app_wdf_wren,
    output reg                          app_wdf_rdy,
    output reg  [DATA_WIDTH-1:0]        app_rd_data,
    output reg                          app_rd_data_end,
    output reg                          app_rd_data_valid
);

    reg [DATA_WIDTH-1:0] mem [0:MEM_DEPTH-1];
    integer i;

    assign ui_clk = clk;
    assign ui_clk_sync_rst = rst;

    always @(posedge clk) begin
        if (rst) begin
            init_calib_complete <= 1'b0;
            app_rdy             <= 1'b0;
            app_wdf_rdy         <= 1'b0;
            app_rd_data         <= {DATA_WIDTH{1'b0}};
            app_rd_data_end     <= 1'b0;
            app_rd_data_valid   <= 1'b0;
            for (i = 0; i < MEM_DEPTH; i = i + 1)
                mem[i] <= {DATA_WIDTH{1'b0}};
        end else begin
            init_calib_complete <= 1'b1;
            app_rdy             <= 1'b1;
            app_wdf_rdy         <= 1'b1;
            app_rd_data_end     <= 1'b0;
            app_rd_data_valid   <= 1'b0;

            if (app_en && app_rdy && app_cmd == 3'b000 && app_wdf_wren && app_wdf_rdy)
                mem[app_addr] <= app_wdf_data;

            if (app_en && app_rdy && app_cmd == 3'b001) begin
                app_rd_data       <= mem[app_addr];
                app_rd_data_end   <= 1'b1;
                app_rd_data_valid <= 1'b1;
            end
        end
    end
endmodule
