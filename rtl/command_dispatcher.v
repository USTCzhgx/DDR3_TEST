`timescale 1ns / 1ps

module command_dispatcher (
    input  wire        clk,
    input  wire        rst,
    input  wire        cmd_valid,
    output wire        cmd_ready,
    input  wire [7:0]  cmd_flag,
    input  wire [7:0]  cmd_chip,
    input  wire [7:0]  cmd_code,
    input  wire [31:0] cmd_addr,
    input  wire [31:0] cmd_len,
    input  wire [31:0] cmd_pattern,
    input  wire [31:0] cmd_times,
    input  wire [7:0]  cmd_cksm,
    input  wire        mig_ready,
    output reg         chip0_start,
    output reg         chip0_clear,
    output reg  [7:0]  chip0_cmd,
    output reg  [31:0] chip0_addr,
    output reg  [31:0] chip0_len,
    output reg  [31:0] chip0_pattern,
    output reg  [31:0] chip0_times,
    input  wire        chip0_done,
    input  wire        chip0_busy,
    input  wire        chip0_error_state,
    input  wire [63:0] chip0_cycle_times,
    input  wire [31:0] chip0_error_byte_num,
    output reg         chip1_start,
    output reg         chip1_clear,
    output reg  [7:0]  chip1_cmd,
    output reg  [31:0] chip1_addr,
    output reg  [31:0] chip1_len,
    output reg  [31:0] chip1_pattern,
    output reg  [31:0] chip1_times,
    input  wire        chip1_done,
    input  wire        chip1_busy,
    input  wire        chip1_error_state,
    input  wire [63:0] chip1_cycle_times,
    input  wire [31:0] chip1_error_byte_num,
    output reg         rsp_req_valid,
    input  wire        rsp_req_ready,
    output reg  [7:0]  rsp_flag,
    output reg  [7:0]  rsp_chip,
    output reg  [7:0]  rsp_cmd,
    output reg  [31:0] rsp_error_byte_num,
    output reg  [63:0] rsp_cycle_times,
    output reg  [7:0]  rsp_state,
    output reg         rsp_has_error_detail
);

    localparam S_IDLE      = 3'd0;
    localparam S_WAIT_OP   = 3'd1;
    localparam S_SEND_RSP0 = 3'd2;
    localparam S_SEND_RSP1 = 3'd3;

    reg [2:0] state;
    reg [7:0] lat_flag;
    reg [7:0] lat_chip;
    reg [7:0] lat_cmd;
    reg       sel0;
    reg       sel1;

    wire op_done = (!sel0 || chip0_done) && (!sel1 || chip1_done);

    assign cmd_ready = (state == S_IDLE) && mig_ready && !rsp_req_valid;

    always @(posedge clk) begin
        if (rst) begin
            state               <= S_IDLE;
            lat_flag            <= 8'd0;
            lat_chip            <= 8'd0;
            lat_cmd             <= 8'd0;
            sel0                <= 1'b0;
            sel1                <= 1'b0;
            chip0_start         <= 1'b0;
            chip1_start         <= 1'b0;
            chip0_clear         <= 1'b0;
            chip1_clear         <= 1'b0;
            chip0_cmd           <= 8'd0;
            chip1_cmd           <= 8'd0;
            chip0_addr          <= 32'd0;
            chip1_addr          <= 32'd0;
            chip0_len           <= 32'd0;
            chip1_len           <= 32'd0;
            chip0_pattern       <= 32'd0;
            chip1_pattern       <= 32'd0;
            chip0_times         <= 32'd0;
            chip1_times         <= 32'd0;
            rsp_req_valid       <= 1'b0;
            rsp_flag            <= 8'd0;
            rsp_chip            <= 8'd0;
            rsp_cmd             <= 8'd0;
            rsp_error_byte_num  <= 32'd0;
            rsp_cycle_times     <= 64'd0;
            rsp_state           <= 8'd0;
            rsp_has_error_detail<= 1'b0;
        end else begin
            chip0_start <= 1'b0;
            chip1_start <= 1'b0;
            chip0_clear <= 1'b0;
            chip1_clear <= 1'b0;

            if (rsp_req_valid && rsp_req_ready)
                rsp_req_valid <= 1'b0;

            case (state)
                S_IDLE: begin
                    if (cmd_valid && cmd_ready) begin
                        lat_flag <= cmd_flag;
                        lat_chip <= cmd_chip;
                        lat_cmd  <= cmd_code;
                        sel0     <= (cmd_chip == 8'd0) || (cmd_chip == 8'd1);
                        sel1     <= (cmd_chip == 8'd0) || (cmd_chip == 8'd2);

                        chip0_cmd     <= cmd_code;
                        chip1_cmd     <= cmd_code;
                        chip0_addr    <= cmd_addr;
                        chip1_addr    <= cmd_addr;
                        chip0_len     <= cmd_len;
                        chip1_len     <= cmd_len;
                        chip0_pattern <= cmd_pattern;
                        chip1_pattern <= cmd_pattern;
                        chip0_times   <= cmd_times;
                        chip1_times   <= cmd_times;

                        case (cmd_code)
                            8'hFF: begin
                                chip0_clear <= (cmd_chip == 8'd0) || (cmd_chip == 8'd1);
                                chip1_clear <= (cmd_chip == 8'd0) || (cmd_chip == 8'd2);
                                rsp_flag    <= cmd_flag;
                                rsp_chip    <= cmd_chip;
                                rsp_cmd     <= cmd_code;
                                rsp_has_error_detail <= 1'b0;
                                rsp_req_valid <= 1'b1;
                            end

                            8'h06: begin
                                rsp_flag        <= cmd_flag;
                                rsp_chip        <= cmd_chip;
                                rsp_cmd         <= cmd_code;
                                rsp_has_error_detail <= 1'b0;
                                rsp_cycle_times <= (cmd_chip == 8'd1) ? chip0_cycle_times :
                                                   (cmd_chip == 8'd2) ? chip1_cycle_times :
                                                   (chip0_cycle_times < chip1_cycle_times ? chip0_cycle_times : chip1_cycle_times);
                                rsp_req_valid   <= 1'b1;
                            end

                            8'h07: begin
                                rsp_flag      <= cmd_flag;
                                rsp_chip      <= cmd_chip;
                                rsp_cmd       <= cmd_code;
                                rsp_has_error_detail <= 1'b0;
                                rsp_state     <= (cmd_chip == 8'd1) ? {7'd0, chip0_error_state} :
                                                 (cmd_chip == 8'd2) ? {7'd0, chip1_error_state} :
                                                 {7'd0, (chip0_error_state | chip1_error_state)};
                                rsp_req_valid <= 1'b1;
                            end

                            8'h02,
                            8'h03: begin
                                chip0_start <= (cmd_chip == 8'd0) || (cmd_chip == 8'd1);
                                chip1_start <= (cmd_chip == 8'd0) || (cmd_chip == 8'd2);
                                state       <= S_WAIT_OP;
                            end

                            8'h05,
                            8'h08: begin
                                chip0_start <= (cmd_chip == 8'd0) || (cmd_chip == 8'd1);
                                chip1_start <= (cmd_chip == 8'd0) || (cmd_chip == 8'd2);
                            end
                        endcase
                    end
                end

                S_WAIT_OP: begin
                    if (op_done) begin
                        rsp_flag <= lat_flag;
                        rsp_cmd  <= lat_cmd;
                        if (lat_cmd == 8'h02) begin
                            rsp_chip      <= lat_chip;
                            rsp_has_error_detail <= 1'b0;
                            rsp_req_valid <= 1'b1;
                            state         <= S_SEND_RSP0;
                        end else begin
                            if (lat_chip == 8'd0) begin
                                rsp_chip             <= 8'd1;
                                rsp_error_byte_num   <= chip0_error_byte_num;
                                rsp_has_error_detail  <= 1'b1;
                                rsp_req_valid        <= 1'b1;
                                state                <= S_SEND_RSP1;
                            end else begin
                                rsp_chip             <= lat_chip;
                                rsp_error_byte_num   <= (lat_chip == 8'd1) ? chip0_error_byte_num : chip1_error_byte_num;
                                rsp_has_error_detail  <= 1'b1;
                                rsp_req_valid        <= 1'b1;
                                state                <= S_SEND_RSP0;
                            end
                        end
                    end
                end

                S_SEND_RSP0: begin
                    if (!rsp_req_valid)
                        state <= S_IDLE;
                end

                S_SEND_RSP1: begin
                    if (!rsp_req_valid) begin
                        rsp_flag            <= lat_flag;
                        rsp_chip            <= 8'd2;
                        rsp_cmd             <= lat_cmd;
                        rsp_error_byte_num  <= chip1_error_byte_num;
                        rsp_has_error_detail <= 1'b1;
                        rsp_req_valid       <= 1'b1;
                        state               <= S_SEND_RSP0;
                    end
                end
            endcase
        end
    end
endmodule
