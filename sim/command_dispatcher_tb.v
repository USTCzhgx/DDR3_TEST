`timescale 1ns / 1ps

module command_dispatcher_tb;
    reg clk = 1'b0;
    reg rst = 1'b1;
    reg cmd_valid = 1'b0;
    wire cmd_ready;
    reg [7:0] cmd_flag = 8'd0;
    reg [7:0] cmd_chip = 8'd0;
    reg [7:0] cmd_code = 8'd0;
    reg [31:0] cmd_addr = 32'd0;
    reg [31:0] cmd_len = 32'd0;
    reg [31:0] cmd_pattern = 32'd0;
    reg [31:0] cmd_times = 32'd0;
    reg [7:0] cmd_cksm = 8'd0;
    reg mig_ready = 1'b1;

    wire chip0_start;
    wire chip0_clear;
    wire [7:0] chip0_cmd;
    wire [31:0] chip0_addr;
    wire [31:0] chip0_len;
    wire [31:0] chip0_pattern;
    wire [31:0] chip0_times;
    reg chip0_done = 1'b0;
    reg chip0_busy = 1'b0;
    reg chip0_error_state = 1'b0;
    reg [63:0] chip0_cycle_times = 64'd0;
    reg [31:0] chip0_error_byte_num = 32'd0;

    wire chip1_start;
    wire chip1_clear;
    wire [7:0] chip1_cmd;
    wire [31:0] chip1_addr;
    wire [31:0] chip1_len;
    wire [31:0] chip1_pattern;
    wire [31:0] chip1_times;
    reg chip1_done = 1'b0;
    reg chip1_busy = 1'b0;
    reg chip1_error_state = 1'b0;
    reg [63:0] chip1_cycle_times = 64'd0;
    reg [31:0] chip1_error_byte_num = 32'd0;

    wire rsp_req_valid;
    reg rsp_req_ready = 1'b1;
    wire [7:0] rsp_flag;
    wire [7:0] rsp_chip;
    wire [7:0] rsp_cmd;
    wire [31:0] rsp_error_byte_num;
    wire [63:0] rsp_cycle_times;
    wire [7:0] rsp_state;
    wire rsp_has_error_detail;

    integer response_count = 0;
    reg [7:0] captured_chip [0:7];
    reg [7:0] captured_cmd [0:7];
    reg [31:0] captured_err [0:7];

    command_dispatcher dut (
        .clk(clk),
        .rst(rst),
        .cmd_valid(cmd_valid),
        .cmd_ready(cmd_ready),
        .cmd_flag(cmd_flag),
        .cmd_chip(cmd_chip),
        .cmd_code(cmd_code),
        .cmd_addr(cmd_addr),
        .cmd_len(cmd_len),
        .cmd_pattern(cmd_pattern),
        .cmd_times(cmd_times),
        .cmd_cksm(cmd_cksm),
        .mig_ready(mig_ready),
        .chip0_start(chip0_start),
        .chip0_clear(chip0_clear),
        .chip0_cmd(chip0_cmd),
        .chip0_addr(chip0_addr),
        .chip0_len(chip0_len),
        .chip0_pattern(chip0_pattern),
        .chip0_times(chip0_times),
        .chip0_done(chip0_done),
        .chip0_busy(chip0_busy),
        .chip0_error_state(chip0_error_state),
        .chip0_cycle_times(chip0_cycle_times),
        .chip0_error_byte_num(chip0_error_byte_num),
        .chip1_start(chip1_start),
        .chip1_clear(chip1_clear),
        .chip1_cmd(chip1_cmd),
        .chip1_addr(chip1_addr),
        .chip1_len(chip1_len),
        .chip1_pattern(chip1_pattern),
        .chip1_times(chip1_times),
        .chip1_done(chip1_done),
        .chip1_busy(chip1_busy),
        .chip1_error_state(chip1_error_state),
        .chip1_cycle_times(chip1_cycle_times),
        .chip1_error_byte_num(chip1_error_byte_num),
        .rsp_req_valid(rsp_req_valid),
        .rsp_req_ready(rsp_req_ready),
        .rsp_flag(rsp_flag),
        .rsp_chip(rsp_chip),
        .rsp_cmd(rsp_cmd),
        .rsp_error_byte_num(rsp_error_byte_num),
        .rsp_cycle_times(rsp_cycle_times),
        .rsp_state(rsp_state),
        .rsp_has_error_detail(rsp_has_error_detail)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (rsp_req_valid && rsp_req_ready) begin
            captured_chip[response_count] <= rsp_chip;
            captured_cmd[response_count]  <= rsp_cmd;
            captured_err[response_count]  <= rsp_error_byte_num;
            response_count <= response_count + 1;
        end
    end

    task send_cmd;
        input [7:0] flag;
        input [7:0] chip;
        input [7:0] code;
        input [31:0] a;
        input [31:0] l;
        input [31:0] p;
        input [31:0] t;
        begin
            wait (cmd_ready);
            @(posedge clk);
            cmd_flag    <= flag;
            cmd_chip    <= chip;
            cmd_code    <= code;
            cmd_addr    <= a;
            cmd_len     <= l;
            cmd_pattern <= p;
            cmd_times   <= t;
            cmd_valid   <= 1'b1;
            @(posedge clk);
            cmd_valid   <= 1'b0;
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);
        rst <= 1'b0;

        // 0x06: chip=0 should return the smaller cycle count.
        chip0_cycle_times <= 64'd8;
        chip1_cycle_times <= 64'd5;
        send_cmd(8'h01, 8'h00, 8'h06, 32'd0, 32'd0, 32'd0, 32'd0);
        wait (response_count == 1);
        if (rsp_cycle_times !== 64'd5 || captured_cmd[0] !== 8'h06) begin
            $display("command_dispatcher_tb FAILED: 0x06 aggregation");
            $stop;
        end

        // 0x07: chip=0 should OR both chip error states.
        chip0_error_state <= 1'b0;
        chip1_error_state <= 1'b1;
        send_cmd(8'h01, 8'h00, 8'h07, 32'd0, 32'd0, 32'd0, 32'd0);
        wait (response_count == 2);
        if (rsp_state !== 8'h01 || captured_cmd[1] !== 8'h07) begin
            $display("command_dispatcher_tb FAILED: 0x07 aggregation");
            $stop;
        end

        // 0x02: chip=1 should only start chip0, then answer after chip0_done.
        send_cmd(8'h01, 8'h01, 8'h02, 32'h10, 32'd4, 32'hA5A55A5A, 32'd0);
        @(posedge clk);
        if (!chip0_start || chip1_start) begin
            $display("command_dispatcher_tb FAILED: 0x02 single-chip start");
            $stop;
        end
        @(posedge clk);
        chip0_done <= 1'b1;
        @(posedge clk);
        chip0_done <= 1'b0;
        wait (response_count == 3);
        if (captured_chip[2] !== 8'h01 || captured_cmd[2] !== 8'h02) begin
            $display("command_dispatcher_tb FAILED: 0x02 response");
            $stop;
        end

        // 0x03: chip=0 should start both chips and return two frames.
        chip0_error_byte_num <= 32'd3;
        chip1_error_byte_num <= 32'd7;
        send_cmd(8'h01, 8'h00, 8'h03, 32'h20, 32'd2, 32'h12345678, 32'd0);
        @(posedge clk);
        if (!chip0_start || !chip1_start) begin
            $display("command_dispatcher_tb FAILED: 0x03 dual-chip start");
            $stop;
        end
        @(posedge clk);
        chip0_done <= 1'b1;
        chip1_done <= 1'b1;
        @(posedge clk);
        chip0_done <= 1'b0;
        chip1_done <= 1'b0;
        wait (response_count == 5);
        if (captured_chip[3] !== 8'h01 ||
            captured_chip[4] !== 8'h02 ||
            captured_cmd[3] !== 8'h03 ||
            captured_cmd[4] !== 8'h03 ||
            captured_err[3] !== 32'd3 ||
            captured_err[4] !== 32'd7) begin
            $display("command_dispatcher_tb FAILED: 0x03 dual response");
            $stop;
        end

        // 0xFF: chip=0 should clear both chips and respond immediately.
        send_cmd(8'h01, 8'h00, 8'hFF, 32'd0, 32'd0, 32'd0, 32'd0);
        @(posedge clk);
        if (!chip0_clear || !chip1_clear) begin
            $display("command_dispatcher_tb FAILED: 0xFF clear");
            $stop;
        end
        wait (response_count == 6);
        if (captured_cmd[5] !== 8'hFF) begin
            $display("command_dispatcher_tb FAILED: 0xFF response");
            $stop;
        end

        $display("command_dispatcher_tb PASSED");
        $finish;
    end
endmodule
