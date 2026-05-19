`timescale 1ns / 1ps

module chip_test_core #(
    parameter integer MIG_ADDR_WIDTH   = 28,
    parameter integer MIG_DATA_WIDTH   = 128,
    parameter integer ERROR_FIFO_DEPTH = 256,
    parameter integer ADDR_SHIFT       = 0
) (
    input  wire                         clk,
    input  wire                         rst,
    input  wire                         init_calib_complete,
    input  wire                         start,
    input  wire                         clear,
    input  wire [7:0]                   cmd,
    input  wire [31:0]                  addr,
    input  wire [31:0]                  len,
    input  wire [31:0]                  pattern,
    input  wire [31:0]                  times,
    output reg                          done,
    output reg                          busy,
    output reg                          error_state,
    output reg  [63:0]                  cycle_times,
    output reg  [31:0]                  error_byte_num,
    output wire                         error_detail_valid,
    output wire [39:0]                  error_detail,
    input  wire                         error_detail_ready,
    output reg  [MIG_ADDR_WIDTH-1:0]   app_addr,
    output reg  [2:0]                   app_cmd,
    output reg                          app_en,
    input  wire                         app_rdy,
    output reg  [MIG_DATA_WIDTH-1:0]   app_wdf_data,
    output reg                          app_wdf_end,
    output reg  [MIG_DATA_WIDTH/8-1:0] app_wdf_mask,
    output reg                          app_wdf_wren,
    input  wire                         app_wdf_rdy,
    input  wire [MIG_DATA_WIDTH-1:0]   app_rd_data,
    input  wire                         app_rd_data_end,
    input  wire                         app_rd_data_valid
);

    localparam integer DATA_BYTES = MIG_DATA_WIDTH / 8;
    localparam integer FIFO_AW    = (ERROR_FIFO_DEPTH <= 2) ? 1 : $clog2(ERROR_FIFO_DEPTH);

    localparam ST_IDLE       = 4'd0;
    localparam ST_WRITE_REQ  = 4'd1;
    localparam ST_READ_REQ   = 4'd2;
    localparam ST_READ_WAIT  = 4'd3;
    localparam ST_LOOP_NEXT  = 4'd4;
    localparam ST_DONE       = 4'd5;

    reg [3:0] state;
    reg [7:0] lat_cmd;
    reg [31:0] base_addr;
    reg [31:0] total_len;
    reg [31:0] lat_pattern;
    reg [31:0] lat_times;
    reg [31:0] index_addr;
    reg        phase_invert;
    reg [FIFO_AW-1:0] wr_ptr;
    reg [FIFO_AW-1:0] rd_ptr;
    reg [FIFO_AW:0]   fifo_count;
    reg [39:0] fifo_mem [0:ERROR_FIFO_DEPTH-1];
    integer i;
    reg [31:0] next_error_count;
    reg [31:0] bad_count_this_word;
    reg [7:0]  bad_byte_value;
    reg        bad_byte_found;

    wire [31:0] active_pattern = phase_invert ? ~lat_pattern : lat_pattern;
    wire [MIG_DATA_WIDTH-1:0] expanded_pattern;

    genvar g;
    generate
        for (g = 0; g < MIG_DATA_WIDTH/32; g = g + 1) begin : GEN_PATTERN
            assign expanded_pattern[g*32 +: 32] = active_pattern;
        end
    endgenerate

    assign error_detail_valid = (fifo_count != 0);
    assign error_detail       = fifo_mem[rd_ptr];

    always @(*) begin
        app_addr     = {MIG_ADDR_WIDTH{1'b0}};
        app_cmd      = 3'b000;
        app_en       = 1'b0;
        app_wdf_data = expanded_pattern;
        app_wdf_end  = 1'b1;
        app_wdf_mask = {MIG_DATA_WIDTH/8{1'b0}};
        app_wdf_wren = 1'b0;

        case (state)
            ST_WRITE_REQ: begin
                app_addr     = (base_addr + index_addr) << ADDR_SHIFT;
                app_cmd      = 3'b000;
                app_en       = 1'b1;
                app_wdf_wren = 1'b1;
            end
            ST_READ_REQ: begin
                app_addr = (base_addr + index_addr) << ADDR_SHIFT;
                app_cmd  = 3'b001;
                app_en   = 1'b1;
            end
        endcase
    end

    always @(posedge clk) begin
        if (rst) begin
            state          <= ST_IDLE;
            lat_cmd        <= 8'd0;
            base_addr      <= 32'd0;
            total_len      <= 32'd0;
            lat_pattern    <= 32'd0;
            lat_times      <= 32'd0;
            index_addr     <= 32'd0;
            phase_invert   <= 1'b0;
            done           <= 1'b0;
            busy           <= 1'b0;
            error_state    <= 1'b0;
            cycle_times    <= 64'd0;
            error_byte_num <= 32'd0;
            wr_ptr         <= {FIFO_AW{1'b0}};
            rd_ptr         <= {FIFO_AW{1'b0}};
            fifo_count     <= {(FIFO_AW+1){1'b0}};
        end else begin
            done <= 1'b0;

            if (clear) begin
                state          <= ST_IDLE;
                busy           <= 1'b0;
                done           <= 1'b0;
                error_state    <= 1'b0;
                cycle_times    <= 64'd0;
                error_byte_num <= 32'd0;
                index_addr     <= 32'd0;
                phase_invert   <= 1'b0;
                wr_ptr         <= {FIFO_AW{1'b0}};
                rd_ptr         <= {FIFO_AW{1'b0}};
                fifo_count     <= {(FIFO_AW+1){1'b0}};
            end else begin
                if (error_detail_valid && error_detail_ready) begin
                    rd_ptr     <= rd_ptr + 1'b1;
                    fifo_count <= fifo_count - 1'b1;
                end

                case (state)
                    ST_IDLE: begin
                        if (start && init_calib_complete) begin
                            lat_cmd        <= cmd;
                            base_addr      <= addr;
                            total_len      <= len;
                            lat_pattern    <= pattern;
                            lat_times      <= times;
                            index_addr     <= 32'd0;
                            phase_invert   <= 1'b0;
                            busy           <= 1'b1;
                            if (len == 32'd0) begin
                                state <= ST_DONE;
                            end else if (cmd == 8'h03 || cmd == 8'h05) begin
                                error_byte_num <= 32'd0;
                                wr_ptr         <= {FIFO_AW{1'b0}};
                                rd_ptr         <= {FIFO_AW{1'b0}};
                                fifo_count     <= {(FIFO_AW+1){1'b0}};
                                state          <= ST_READ_REQ;
                            end else begin
                                state <= ST_WRITE_REQ;
                            end
                        end
                    end

                    ST_WRITE_REQ: begin
                        if (app_rdy && app_wdf_rdy) begin
                            if (index_addr + 1'b1 >= total_len) begin
                                index_addr <= 32'd0;
                                if (lat_cmd == 8'h02) begin
                                    state <= ST_DONE;
                                end else begin
                                    state <= ST_READ_REQ;
                                end
                            end else begin
                                index_addr <= index_addr + 1'b1;
                            end
                        end
                    end

                    ST_READ_REQ: begin
                        if (app_rdy)
                            state <= ST_READ_WAIT;
                    end

                    ST_READ_WAIT: begin
                        if (app_rd_data_valid) begin
                            bad_count_this_word = 32'd0;
                            bad_byte_found      = 1'b0;
                            bad_byte_value      = 8'd0;
                            for (i = 0; i < DATA_BYTES; i = i + 1) begin
                                if (app_rd_data[i*8 +: 8] != expanded_pattern[i*8 +: 8]) begin
                                    bad_count_this_word = bad_count_this_word + 1'b1;
                                    if (!bad_byte_found) begin
                                        bad_byte_found = 1'b1;
                                        bad_byte_value = app_rd_data[i*8 +: 8];
                                    end
                                end
                            end

                            next_error_count = error_byte_num + bad_count_this_word;
                            error_byte_num   <= next_error_count;

                            if (bad_count_this_word != 0) begin
                                if (lat_cmd == 8'h03) begin
                                    if (fifo_count < ERROR_FIFO_DEPTH) begin
                                        fifo_mem[wr_ptr] <= {base_addr + index_addr, bad_byte_value};
                                        wr_ptr           <= wr_ptr + 1'b1;
                                        fifo_count       <= fifo_count + 1'b1;
                                    end
                                end else begin
                                    error_state <= 1'b1;
                                end
                            end

                            if (index_addr + 1'b1 >= total_len) begin
                                index_addr <= 32'd0;
                                state      <= ST_LOOP_NEXT;
                            end else begin
                                index_addr <= index_addr + 1'b1;
                                state      <= ST_READ_REQ;
                            end
                        end
                    end

                    ST_LOOP_NEXT: begin
                        if (lat_cmd == 8'h03) begin
                            state <= ST_DONE;
                        end else begin
                            cycle_times <= cycle_times + 1'b1;
                            if ((lat_times != 32'd0) && ((cycle_times + 1'b1) >= lat_times)) begin
                                state <= ST_DONE;
                            end else begin
                                if (lat_cmd == 8'h08)
                                    phase_invert <= ~phase_invert;
                                state <= (lat_cmd == 8'h05) ? ST_READ_REQ : ST_WRITE_REQ;
                            end
                        end
                    end

                    ST_DONE: begin
                        done <= 1'b1;
                        busy <= 1'b0;
                        state <= ST_IDLE;
                    end
                endcase
            end
        end
    end
endmodule
