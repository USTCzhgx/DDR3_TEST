`timescale 1ns / 1ps

module chip_test_core_tb;
    reg clk = 1'b0;
    reg rst = 1'b1;
    reg init_calib_complete = 1'b1;
    reg start = 1'b0;
    reg clear = 1'b0;
    reg [7:0] cmd = 8'd0;
    reg [31:0] addr = 32'd0;
    reg [31:0] len = 32'd0;
    reg [31:0] pattern = 32'd0;
    reg [31:0] times = 32'd0;
    wire done;
    wire busy;
    wire error_state;
    wire [63:0] cycle_times;
    wire [31:0] error_byte_num;
    wire error_detail_valid;
    wire [39:0] error_detail;
    reg error_detail_ready = 1'b0;
    wire [27:0] app_addr;
    wire [2:0] app_cmd;
    wire app_en;
    reg app_rdy = 1'b1;
    wire [127:0] app_wdf_data;
    wire app_wdf_end;
    wire [15:0] app_wdf_mask;
    wire app_wdf_wren;
    reg app_wdf_rdy = 1'b1;
    reg [127:0] app_rd_data = 128'd0;
    reg app_rd_data_end = 1'b0;
    reg app_rd_data_valid = 1'b0;

    integer write_count = 0;
    integer read_count = 0;

    chip_test_core #(
        .MIG_ADDR_WIDTH(28),
        .MIG_DATA_WIDTH(128),
        .ERROR_FIFO_DEPTH(4),
        .ADDR_SHIFT(0)
    ) dut (
        .clk(clk),
        .rst(rst),
        .init_calib_complete(init_calib_complete),
        .start(start),
        .clear(clear),
        .cmd(cmd),
        .addr(addr),
        .len(len),
        .pattern(pattern),
        .times(times),
        .done(done),
        .busy(busy),
        .error_state(error_state),
        .cycle_times(cycle_times),
        .error_byte_num(error_byte_num),
        .error_detail_valid(error_detail_valid),
        .error_detail(error_detail),
        .error_detail_ready(error_detail_ready),
        .app_addr(app_addr),
        .app_cmd(app_cmd),
        .app_en(app_en),
        .app_rdy(app_rdy),
        .app_wdf_data(app_wdf_data),
        .app_wdf_end(app_wdf_end),
        .app_wdf_mask(app_wdf_mask),
        .app_wdf_wren(app_wdf_wren),
        .app_wdf_rdy(app_wdf_rdy),
        .app_rd_data(app_rd_data),
        .app_rd_data_end(app_rd_data_end),
        .app_rd_data_valid(app_rd_data_valid)
    );

    always #5 clk = ~clk;

    always @(posedge clk) begin
        app_rd_data_valid <= 1'b0;
        app_rd_data_end   <= 1'b0;

        if (app_en && app_rdy && app_cmd == 3'b000 && app_wdf_wren && app_wdf_rdy)
            write_count <= write_count + 1;

        if (app_en && app_rdy && app_cmd == 3'b001) begin
            read_count        <= read_count + 1;
            app_rd_data_valid <= 1'b1;
            app_rd_data_end   <= 1'b1;
            if (cmd == 8'h03)
                app_rd_data <= {4{32'hDEADBEEF}};
            else
                app_rd_data <= {4{pattern}};
        end
    end

    task pulse_start;
        begin
            @(posedge clk);
            start <= 1'b1;
            @(posedge clk);
            start <= 1'b0;
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);
        rst <= 1'b0;

        // 0x02 write 3 addresses.
        cmd     <= 8'h02;
        addr    <= 32'h10;
        len     <= 32'd3;
        pattern <= 32'hA5A5_5A5A;
        times   <= 32'd0;
        pulse_start();
        wait (done);
        if (write_count != 3 || busy != 1'b0) begin
            $display("chip_test_core_tb FAILED: write path");
            $stop;
        end

        // 0x03 read compare with mismatch should record error detail.
        write_count <= 0;
        read_count  <= 0;
        cmd         <= 8'h03;
        addr        <= 32'h20;
        len         <= 32'd2;
        pattern     <= 32'h1234_5678;
        pulse_start();
        wait (done);
        if (read_count != 2 || error_byte_num == 0 || !error_detail_valid) begin
            $display("chip_test_core_tb FAILED: read compare path");
            $stop;
        end
        if (error_detail[39:8] !== 32'h0000_0020) begin
            $display("chip_test_core_tb FAILED: error address");
            $stop;
        end

        // Drain one detail entry.
        @(posedge clk);
        error_detail_ready <= 1'b1;
        @(posedge clk);
        error_detail_ready <= 1'b0;

        // 0x05 looped read compare for 2 cycles, no mismatch.
        cmd     <= 8'h05;
        addr    <= 32'h30;
        len     <= 32'd1;
        pattern <= 32'hCAFE_BABE;
        times   <= 32'd2;
        pulse_start();
        wait (done);
        if (cycle_times != 64'd2 || error_state != 1'b0) begin
            $display("chip_test_core_tb FAILED: looped read path");
            $stop;
        end

        // 0x08 infinite loop should stop and clear on command.
        cmd     <= 8'h08;
        addr    <= 32'h40;
        len     <= 32'd1;
        pattern <= 32'h0F0F_F0F0;
        times   <= 32'd0;
        pulse_start();
        wait (cycle_times >= 64'd1);
        @(posedge clk);
        clear <= 1'b1;
        @(posedge clk);
        clear <= 1'b0;
        @(negedge clk);
        if (busy != 1'b0 || cycle_times != 64'd0 || error_state != 1'b0) begin
            $display("chip_test_core_tb FAILED: clear path");
            $stop;
        end

        $display("chip_test_core_tb PASSED");
        $finish;
    end
endmodule
