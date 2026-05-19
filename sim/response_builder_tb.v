`timescale 1ns / 1ps

module response_builder_tb;
    reg clk = 1'b0;
    reg rst = 1'b1;
    reg rsp_req_valid = 1'b0;
    wire rsp_req_ready;
    reg [7:0] rsp_flag = 8'd0;
    reg [7:0] rsp_chip = 8'd0;
    reg [7:0] rsp_cmd = 8'd0;
    reg [31:0] rsp_error_byte_num = 32'd0;
    reg [63:0] rsp_cycle_times = 64'd0;
    reg [7:0] rsp_state = 8'd0;
    reg rsp_has_error_detail = 1'b0;
    reg error_detail_valid = 1'b0;
    reg [39:0] error_detail = 40'd0;
    wire error_detail_ready;
    wire tx_byte_valid;
    reg tx_byte_ready = 1'b1;
    wire [7:0] tx_byte;

    reg [7:0] capture [0:31];
    integer cap_count = 0;

    response_builder dut (
        .clk(clk),
        .rst(rst),
        .rsp_req_valid(rsp_req_valid),
        .rsp_req_ready(rsp_req_ready),
        .rsp_flag(rsp_flag),
        .rsp_chip(rsp_chip),
        .rsp_cmd(rsp_cmd),
        .rsp_error_byte_num(rsp_error_byte_num),
        .rsp_cycle_times(rsp_cycle_times),
        .rsp_state(rsp_state),
        .rsp_has_error_detail(rsp_has_error_detail),
        .error_detail_valid(error_detail_valid),
        .error_detail(error_detail),
        .error_detail_ready(error_detail_ready),
        .tx_byte_valid(tx_byte_valid),
        .tx_byte_ready(tx_byte_ready),
        .tx_byte(tx_byte)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (tx_byte_valid && tx_byte_ready) begin
            capture[cap_count] <= tx_byte;
            cap_count <= cap_count + 1;
        end
    end

    task issue_response;
        input [7:0]  flag;
        input [7:0]  chip;
        input [7:0]  code;
        input [31:0] err_count;
        input [63:0] cycles;
        input [7:0]  state;
        input        has_detail;
        begin
            wait (rsp_req_ready);
            @(posedge clk);
            rsp_flag             <= flag;
            rsp_chip             <= chip;
            rsp_cmd              <= code;
            rsp_error_byte_num   <= err_count;
            rsp_cycle_times      <= cycles;
            rsp_state            <= state;
            rsp_has_error_detail <= has_detail;
            rsp_req_valid        <= 1'b1;
            @(posedge clk);
            rsp_req_valid        <= 1'b0;
        end
    endtask

    task check_byte;
        input integer idx;
        input [7:0] exp;
        begin
            if (capture[idx] !== exp) begin
                $display("response_builder_tb FAILED at %0d: got %02x expected %02x", idx, capture[idx], exp);
                $stop;
            end
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);
        rst <= 1'b0;

        // 0x06 fixed response
        issue_response(8'h01, 8'h00, 8'h06, 32'd0, 64'h0102030405060708, 8'd0, 1'b0);
        wait (cap_count == 13);
        check_byte(0, 8'hFC);
        check_byte(1, 8'h90);
        check_byte(2, 8'h01);
        check_byte(3, 8'h00);
        check_byte(4, 8'h06);
        check_byte(5, 8'h01);
        check_byte(12, 8'h08);

        // 0x07 fixed response
        cap_count = 0;
        issue_response(8'h01, 8'h02, 8'h07, 32'd0, 64'd0, 8'h01, 1'b0);
        wait (cap_count == 6);
        check_byte(0, 8'hFC);
        check_byte(4, 8'h07);
        check_byte(5, 8'h01);

        // 0x03 response with one error detail entry
        cap_count = 0;
        error_detail       <= 40'h11223344AA;
        error_detail_valid <= 1'b1;
        issue_response(8'h01, 8'h01, 8'h03, 32'd1, 64'd0, 8'd0, 1'b1);
        wait (error_detail_ready);
        @(posedge clk);
        error_detail_valid <= 1'b0;
        wait (cap_count == 14);
        check_byte(0, 8'hFC);
        check_byte(4, 8'h03);
        check_byte(8, 8'h01);
        check_byte(9, 8'h11);
        check_byte(10, 8'h22);
        check_byte(11, 8'h33);
        check_byte(12, 8'h44);
        check_byte(13, 8'hAA);

        $display("response_builder_tb PASSED");
        $finish;
    end
endmodule
