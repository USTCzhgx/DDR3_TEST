`timescale 1ns / 1ps

module protocol_parser_tb;
    reg clk = 1'b0;
    reg rst = 1'b1;
    reg rx_byte_valid = 1'b0;
    reg [7:0] rx_byte = 8'd0;
    wire cmd_valid;
    reg cmd_ready = 1'b1;
    wire [7:0] cmd_flag;
    wire [7:0] cmd_chip;
    wire [7:0] cmd_code;
    wire [31:0] cmd_addr;
    wire [31:0] cmd_len;
    wire [31:0] cmd_pattern;
    wire [31:0] cmd_times;
    wire [7:0] cmd_cksm;

    protocol_parser #(
        .BOARD_ID(8'h01)
    ) dut (
        .clk(clk),
        .rst(rst),
        .rx_byte_valid(rx_byte_valid),
        .rx_byte(rx_byte),
        .cmd_valid(cmd_valid),
        .cmd_ready(cmd_ready),
        .cmd_flag(cmd_flag),
        .cmd_chip(cmd_chip),
        .cmd_code(cmd_code),
        .cmd_addr(cmd_addr),
        .cmd_len(cmd_len),
        .cmd_pattern(cmd_pattern),
        .cmd_times(cmd_times),
        .cmd_cksm(cmd_cksm)
    );

    always #5 clk = ~clk;

    task send_byte;
        input [7:0] data;
        begin
            @(posedge clk);
            rx_byte       <= data;
            rx_byte_valid <= 1'b1;
            @(posedge clk);
            rx_byte_valid <= 1'b0;
        end
    endtask

    task expect_command;
        input [7:0]  exp_flag;
        input [7:0]  exp_chip;
        input [7:0]  exp_cmd;
        input [31:0] exp_addr;
        input [31:0] exp_len;
        input [31:0] exp_pattern;
        input [31:0] exp_times;
        input [7:0]  exp_cksm;
        begin
            wait (cmd_valid);
            if (cmd_flag !== exp_flag ||
                cmd_chip !== exp_chip ||
                cmd_code !== exp_cmd ||
                cmd_addr !== exp_addr ||
                cmd_len !== exp_len ||
                cmd_pattern !== exp_pattern ||
                cmd_times !== exp_times ||
                cmd_cksm !== exp_cksm) begin
                $display("protocol_parser_tb FAILED");
                $stop;
            end
            @(posedge clk);
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);
        rst <= 1'b0;

        // Short frame: EB 90 flag chip 07 CKSM
        send_byte(8'hEB);
        send_byte(8'h90);
        send_byte(8'h01);
        send_byte(8'h02);
        send_byte(8'h07);
        send_byte(8'h00);
        expect_command(8'h01, 8'h02, 8'h07, 32'd0, 32'd0, 32'd0, 32'd0, 8'h00);

        // Long frame: EB 90 flag chip 03 addr len pattern times CKSM
        send_byte(8'hEB);
        send_byte(8'h90);
        send_byte(8'h00);
        send_byte(8'h01);
        send_byte(8'h03);
        send_byte(8'h12); send_byte(8'h34); send_byte(8'h56); send_byte(8'h78);
        send_byte(8'h00); send_byte(8'h00); send_byte(8'h00); send_byte(8'h10);
        send_byte(8'hAA); send_byte(8'h55); send_byte(8'hCC); send_byte(8'h33);
        send_byte(8'h00); send_byte(8'h00); send_byte(8'h00); send_byte(8'h05);
        send_byte(8'h5A);
        expect_command(8'h00, 8'h01, 8'h03, 32'h12345678, 32'h00000010, 32'hAA55CC33, 32'h00000005, 8'h5A);

        // Wrong board ID should be ignored.
        send_byte(8'hEB);
        send_byte(8'h90);
        send_byte(8'h02);
        send_byte(8'h01);
        send_byte(8'h06);
        send_byte(8'h00);
        repeat (4) @(posedge clk);
        if (cmd_valid) begin
            $display("protocol_parser_tb FAILED: wrong board accepted");
            $stop;
        end

        $display("protocol_parser_tb PASSED");
        $finish;
    end
endmodule
