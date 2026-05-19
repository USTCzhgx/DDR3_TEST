`timescale 1ns / 1ps

module ddr3_htol_ctrl_top_tb;
    reg clk = 1'b0;
    reg rst = 1'b1;
    reg rs485_rx = 1'b1;
    wire rs485_tx;
    wire rs485_de;
    wire rs485_re_n;
    wire led_init_done;
    wire led_busy;
    wire led_error;

    localparam integer CLK_HZ   = 2_000_000;
    localparam integer UART_BPS = 100_000;
    localparam integer BIT_CYCLES = CLK_HZ / UART_BPS;

    ddr3_htol_ctrl_top #(
        .BOARD_ID(8'h01),
        .UART_BAUD(UART_BPS),
        .CTRL_CLK_HZ(CLK_HZ),
        .ERROR_FIFO_DEPTH(8)
    ) dut (
        .clk(clk),
        .rst(rst),
        .rs485_rx(rs485_rx),
        .rs485_tx(rs485_tx),
        .rs485_de(rs485_de),
        .rs485_re_n(rs485_re_n),
        .led_init_done(led_init_done),
        .led_busy(led_busy),
        .led_error(led_error)
    );

    always #500 clk = ~clk;

    task uart_send_byte;
        input [7:0] data;
        integer i;
        begin
            rs485_rx <= 1'b0;
            repeat (BIT_CYCLES) @(posedge clk);
            for (i = 0; i < 8; i = i + 1) begin
                rs485_rx <= data[i];
                repeat (BIT_CYCLES) @(posedge clk);
            end
            rs485_rx <= 1'b1;
            repeat (BIT_CYCLES) @(posedge clk);
        end
    endtask

    task send_short_cmd;
        input [7:0] chip;
        input [7:0] code;
        begin
            uart_send_byte(8'hEB);
            uart_send_byte(8'h90);
            uart_send_byte(8'h01);
            uart_send_byte(chip);
            uart_send_byte(code);
            uart_send_byte(8'h00);
        end
    endtask

    task send_long_cmd;
        input [7:0] chip;
        input [7:0] code;
        input [31:0] a;
        input [31:0] l;
        input [31:0] p;
        input [31:0] t;
        begin
            uart_send_byte(8'hEB);
            uart_send_byte(8'h90);
            uart_send_byte(8'h01);
            uart_send_byte(chip);
            uart_send_byte(code);
            uart_send_byte(a[31:24]);
            uart_send_byte(a[23:16]);
            uart_send_byte(a[15:8]);
            uart_send_byte(a[7:0]);
            uart_send_byte(l[31:24]);
            uart_send_byte(l[23:16]);
            uart_send_byte(l[15:8]);
            uart_send_byte(l[7:0]);
            uart_send_byte(p[31:24]);
            uart_send_byte(p[23:16]);
            uart_send_byte(p[15:8]);
            uart_send_byte(p[7:0]);
            uart_send_byte(t[31:24]);
            uart_send_byte(t[23:16]);
            uart_send_byte(t[15:8]);
            uart_send_byte(t[7:0]);
            uart_send_byte(8'h00);
        end
    endtask

    initial begin
        repeat (5) @(posedge clk);
        rst <= 1'b0;
        wait (led_init_done);

        // 单芯片写
        send_long_cmd(8'h01, 8'h02, 32'h0000_0010, 32'd200, 32'hA5A5_5A5A, 32'd0);
        wait (!led_busy);

        // 单芯片回读对比，应为正常
        send_long_cmd(8'h01, 8'h03, 32'h0000_0010, 32'd200, 32'hA5A5_5A5A, 32'd0);
        wait (!led_busy);
        if (led_error !== 1'b0) begin
            $display("ddr3_htol_ctrl_top_tb FAILED: unexpected error after 0x03");
            $stop;
        end

        // 双芯片循环读，两颗芯片都应完成 2 次
        send_long_cmd(8'h00, 8'h05, 32'h0000_0010, 32'd1, 32'hA5A5_5A5A, 32'd200);
        wait (!led_busy);

        // 查询次数命令应能正常返回
        send_short_cmd(8'h00, 8'h06);

        // 启动无限循环，再通过 0xFF 停止
        send_long_cmd(8'h00, 8'h08, 32'h0000_0020, 32'd1, 32'h55AA_55AA, 32'd0);
        wait (led_busy);
        send_short_cmd(8'h00, 8'hFF);
        repeat (20) @(posedge clk);
        if (led_busy !== 1'b0) begin
            $display("ddr3_htol_ctrl_top_tb FAILED: stop command did not clear busy");
            $stop;
        end

        $display("ddr3_htol_ctrl_top_tb PASSED");
        $finish;
    end
endmodule
