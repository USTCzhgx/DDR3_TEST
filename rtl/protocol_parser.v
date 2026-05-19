`timescale 1ns / 1ps

module protocol_parser #(
    parameter [7:0] BOARD_ID = 8'h01
) (
    input  wire        clk,
    input  wire        rst,
    input  wire        rx_byte_valid,
    input  wire [7:0]  rx_byte,
    output reg         cmd_valid,
    input  wire        cmd_ready,
    output reg  [7:0]  cmd_flag,
    output reg  [7:0]  cmd_chip,
    output reg  [7:0]  cmd_code,
    output reg  [31:0] cmd_addr,
    output reg  [31:0] cmd_len,
    output reg  [31:0] cmd_pattern,
    output reg  [31:0] cmd_times,
    output reg  [7:0]  cmd_cksm
);

    localparam S_IDLE  = 3'd0;
    localparam S_HEAD  = 3'd1;
    localparam S_FLAG  = 3'd2;
    localparam S_CHIP  = 3'd3;
    localparam S_CMD   = 3'd4;
    localparam S_BODY  = 3'd5;
    localparam S_HOLD  = 3'd6;

    reg [2:0] state;
    reg [4:0] body_count;
    reg       is_long_cmd;

    function is_long;
        input [7:0] code;
        begin
            is_long = (code == 8'h02) ||
                      (code == 8'h03) ||
                      (code == 8'h05) ||
                      (code == 8'h08);
        end
    endfunction

    always @(posedge clk) begin
        if (rst) begin
            state        <= S_IDLE;
            body_count   <= 5'd0;
            is_long_cmd  <= 1'b0;
            cmd_valid    <= 1'b0;
            cmd_flag     <= 8'd0;
            cmd_chip     <= 8'd0;
            cmd_code     <= 8'd0;
            cmd_addr     <= 32'd0;
            cmd_len      <= 32'd0;
            cmd_pattern  <= 32'd0;
            cmd_times    <= 32'd0;
            cmd_cksm     <= 8'd0;
        end else begin
            if (cmd_valid && cmd_ready)
                cmd_valid <= 1'b0;

            case (state)
                S_IDLE: begin
                    if (rx_byte_valid && rx_byte == 8'hEB)
                        state <= S_HEAD;
                end

                S_HEAD: begin
                    if (rx_byte_valid) begin
                        if (rx_byte == 8'h90)
                            state <= S_FLAG;
                        else if (rx_byte == 8'hEB)
                            state <= S_HEAD;
                        else
                            state <= S_IDLE;
                    end
                end

                S_FLAG: begin
                    if (rx_byte_valid) begin
                        cmd_flag <= rx_byte;
                        state    <= S_CHIP;
                    end
                end

                S_CHIP: begin
                    if (rx_byte_valid) begin
                        cmd_chip <= rx_byte;
                        state    <= S_CMD;
                    end
                end

                S_CMD: begin
                    if (rx_byte_valid) begin
                        cmd_code    <= rx_byte;
                        is_long_cmd <= is_long(rx_byte);
                        body_count  <= 5'd0;
                        cmd_addr    <= 32'd0;
                        cmd_len     <= 32'd0;
                        cmd_pattern <= 32'd0;
                        cmd_times   <= 32'd0;
                        state       <= S_BODY;
                    end
                end

                S_BODY: begin
                    if (rx_byte_valid) begin
                        if (is_long_cmd) begin
                            case (body_count)
                                5'd0:  cmd_addr[31:24]    <= rx_byte;
                                5'd1:  cmd_addr[23:16]    <= rx_byte;
                                5'd2:  cmd_addr[15:8]     <= rx_byte;
                                5'd3:  cmd_addr[7:0]      <= rx_byte;
                                5'd4:  cmd_len[31:24]     <= rx_byte;
                                5'd5:  cmd_len[23:16]     <= rx_byte;
                                5'd6:  cmd_len[15:8]      <= rx_byte;
                                5'd7:  cmd_len[7:0]       <= rx_byte;
                                5'd8:  cmd_pattern[31:24] <= rx_byte;
                                5'd9:  cmd_pattern[23:16] <= rx_byte;
                                5'd10: cmd_pattern[15:8]  <= rx_byte;
                                5'd11: cmd_pattern[7:0]   <= rx_byte;
                                5'd12: cmd_times[31:24]   <= rx_byte;
                                5'd13: cmd_times[23:16]   <= rx_byte;
                                5'd14: cmd_times[15:8]    <= rx_byte;
                                5'd15: cmd_times[7:0]     <= rx_byte;
                                5'd16: begin
                                    cmd_cksm <= rx_byte;
                                    if ((cmd_flag == 8'd0) || (cmd_flag == BOARD_ID))
                                        cmd_valid <= 1'b1;
                                    state <= S_HOLD;
                                end
                            endcase
                            if (body_count != 5'd16)
                                body_count <= body_count + 1'b1;
                        end else begin
                            cmd_cksm <= rx_byte;
                            if ((cmd_flag == 8'd0) || (cmd_flag == BOARD_ID))
                                cmd_valid <= 1'b1;
                            state <= S_HOLD;
                        end
                    end
                end

                S_HOLD: begin
                    if (!cmd_valid || (cmd_valid && cmd_ready))
                        state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end
endmodule
