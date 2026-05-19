`timescale 1ns / 1ps

module response_builder (
    input  wire        clk,
    input  wire        rst,
    input  wire        rsp_req_valid,
    output wire        rsp_req_ready,
    input  wire [7:0]  rsp_flag,
    input  wire [7:0]  rsp_chip,
    input  wire [7:0]  rsp_cmd,
    input  wire [31:0] rsp_error_byte_num,
    input  wire [63:0] rsp_cycle_times,
    input  wire [7:0]  rsp_state,
    input  wire        rsp_has_error_detail,
    input  wire        error_detail_valid,
    input  wire [39:0] error_detail,
    output reg         error_detail_ready,
    output reg         tx_byte_valid,
    input  wire        tx_byte_ready,
    output reg  [7:0]  tx_byte
);

    localparam S_IDLE   = 3'd0;
    localparam S_FIXED  = 3'd1;
    localparam S_ERRHDR = 3'd2;
    localparam S_ERRDET = 3'd3;

    reg [2:0] state;
    reg [3:0] index;
    reg [7:0]  lat_flag;
    reg [7:0]  lat_chip;
    reg [7:0]  lat_cmd;
    reg [31:0] lat_error_count;
    reg [63:0] lat_cycle_times;
    reg [7:0]  lat_state;
    reg        lat_has_detail;
    reg [39:0] lat_detail;

    assign rsp_req_ready = (state == S_IDLE);

    always @(*) begin
        tx_byte_valid      = 1'b0;
        tx_byte            = 8'd0;
        error_detail_ready = 1'b0;

        case (state)
            S_FIXED: begin
                tx_byte_valid = 1'b1;
                case (index)
                    4'd0: tx_byte = 8'hFC;
                    4'd1: tx_byte = 8'h90;
                    4'd2: tx_byte = lat_flag;
                    4'd3: tx_byte = lat_chip;
                    4'd4: tx_byte = lat_cmd;
                    4'd5: tx_byte = (lat_cmd == 8'h07) ? lat_state : lat_cycle_times[63:56];
                    4'd6: tx_byte = lat_cycle_times[55:48];
                    4'd7: tx_byte = lat_cycle_times[47:40];
                    4'd8: tx_byte = lat_cycle_times[39:32];
                    4'd9: tx_byte = lat_cycle_times[31:24];
                    4'd10: tx_byte = lat_cycle_times[23:16];
                    4'd11: tx_byte = lat_cycle_times[15:8];
                    4'd12: tx_byte = lat_cycle_times[7:0];
                    4'd13: tx_byte = lat_state;
                    default: tx_byte = 8'd0;
                endcase
            end

            S_ERRHDR: begin
                tx_byte_valid = 1'b1;
                case (index)
                    4'd0: tx_byte = 8'hFC;
                    4'd1: tx_byte = 8'h90;
                    4'd2: tx_byte = lat_flag;
                    4'd3: tx_byte = lat_chip;
                    4'd4: tx_byte = lat_cmd;
                    4'd5: tx_byte = lat_error_count[31:24];
                    4'd6: tx_byte = lat_error_count[23:16];
                    4'd7: tx_byte = lat_error_count[15:8];
                    4'd8: tx_byte = lat_error_count[7:0];
                    default: tx_byte = 8'd0;
                endcase
            end

            S_ERRDET: begin
                if (index == 4'd0) begin
                    if (error_detail_valid) begin
                        tx_byte_valid = 1'b1;
                        tx_byte       = error_detail[39:32];
                    end
                end else begin
                    tx_byte_valid = 1'b1;
                    case (index)
                        4'd1: tx_byte = lat_detail[31:24];
                        4'd2: tx_byte = lat_detail[23:16];
                        4'd3: tx_byte = lat_detail[15:8];
                        4'd4: tx_byte = lat_detail[7:0];
                        default: tx_byte = 8'd0;
                    endcase
                end
                error_detail_ready = (index == 4'd0) && tx_byte_ready && error_detail_valid;
            end
        endcase
    end

    always @(posedge clk) begin
        if (rst) begin
            state          <= S_IDLE;
            index          <= 4'd0;
            lat_flag       <= 8'd0;
            lat_chip       <= 8'd0;
            lat_cmd        <= 8'd0;
            lat_error_count<= 32'd0;
            lat_cycle_times<= 64'd0;
            lat_state      <= 8'd0;
            lat_has_detail <= 1'b0;
            lat_detail     <= 40'd0;
        end else begin
            if (state == S_IDLE && rsp_req_valid) begin
                lat_flag        <= rsp_flag;
                lat_chip        <= rsp_chip;
                lat_cmd         <= rsp_cmd;
                lat_error_count <= rsp_error_byte_num;
                lat_cycle_times <= rsp_cycle_times;
                lat_state       <= rsp_state;
                lat_has_detail  <= rsp_has_error_detail;
                index           <= 4'd0;
                if (rsp_cmd == 8'h03)
                    state <= S_ERRHDR;
                else
                    state <= S_FIXED;
            end else if (tx_byte_valid && tx_byte_ready) begin
                case (state)
                    S_FIXED: begin
                        if ((lat_cmd == 8'h06 && index == 4'd12) ||
                            (lat_cmd == 8'h07 && index == 4'd5)  ||
                            ((lat_cmd == 8'hFF || lat_cmd == 8'h02) && index == 4'd4)) begin
                            state <= S_IDLE;
                            index <= 4'd0;
                        end else begin
                            index <= index + 1'b1;
                        end
                    end

                    S_ERRHDR: begin
                        if (index == 4'd8) begin
                            if (lat_has_detail && error_detail_valid) begin
                                state <= S_ERRDET;
                                index <= 4'd0;
                            end else begin
                                state <= S_IDLE;
                                index <= 4'd0;
                            end
                        end else begin
                            index <= index + 1'b1;
                        end
                    end

                    S_ERRDET: begin
                        if (index == 4'd0) begin
                            lat_detail <= error_detail;
                            index      <= 4'd1;
                        end else if (index == 4'd4) begin
                            if (!error_detail_valid) begin
                                state <= S_IDLE;
                                index <= 4'd0;
                            end else begin
                                index <= 4'd0;
                            end
                        end else begin
                            index <= index + 1'b1;
                        end
                    end
                endcase
            end
        end
    end
endmodule
