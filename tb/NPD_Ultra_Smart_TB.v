//==============================================================================
// Testbench   : NPD_Ultra_Smart_TB
// Project     : Variable Latency Non-Performing Divider (VLNPD)
// Author      : Yogesh Chandrawanshi (ygschandrawanshi69@gmail.com)
// Description : Comparative self-checking verification testbench running
//               VLNPD_Std alongside fixed-latency NPD_Std_Baseline and
//               golden arithmetic across directed corner cases and 100
//               randomized 32-bit operands, reporting measured cycle speedup.
//==============================================================================

`timescale 1ns / 1ps

module NPD_Ultra_Smart_TB;

    parameter WIDTH = 32;

    reg                        clk, rst, div_en;
    reg  [WIDTH-1:0]           Dividend, Divisor;

    wire [WIDTH-1:0]           Quotient, Remainder;
    wire                       Division_Invalid;
    wire                       Div_Complete;
    wire [$clog2(WIDTH+1)-1:0] Cycles_Used;

    wire [WIDTH-1:0]           Base_Quotient, Base_Remainder;
    wire                       Base_Complete;
    wire [$clog2(WIDTH+1)-1:0] Base_Cycles;

    integer pass_cnt        = 0;
    integer fail_cnt        = 0;
    integer total_vl_cycles = 0;
    integer total_bs_cycles = 0;
    integer min_vl_cycles   = 999;
    integer max_vl_cycles   = 0;
    integer seed            = 32'h2026_0115;

    // Proposed Variable-Latency Divider
    VLNPD_Std #(
        .WIDTH(WIDTH)
    ) DUT (
        .clk              (clk),
        .rst              (rst),
        .div_en           (div_en),
        .Dividend         (Dividend),
        .Divisor          (Divisor),
        .Remainder        (Remainder),
        .Quotient         (Quotient),
        .Div_Complete     (Div_Complete),
        .Division_Invalid (Division_Invalid),
        .Cycles_Used      (Cycles_Used)
    );

    // Fixed-Latency Baseline Divider (for comparative benchmarking)
    NPD_Std_Baseline #(
        .WIDTH(WIDTH)
    ) BASELINE (
        .clk          (clk),
        .rst          (rst),
        .div_en       (div_en),
        .Dividend     (Dividend),
        .Divisor      (Divisor),
        .Remainder    (Base_Remainder),
        .Quotient     (Base_Quotient),
        .Div_Complete (Base_Complete),
        .Cycles_Used  (Base_Cycles)
    );

    always #5 clk = ~clk;

    task run_test;
        input [WIDTH-1:0] t_dividend;
        input [WIDTH-1:0] t_divisor;
        input             verbose;

        reg [WIDTH-1:0]           exp_Q;
        reg [WIDTH-1:0]           exp_R;
        reg [WIDTH-1:0]           got_Q;
        reg [WIDTH-1:0]           got_R;
        reg                       got_inv;
        reg [$clog2(WIDTH+1)-1:0] got_cyc;
        begin
            Dividend = t_dividend;
            Divisor  = t_divisor;

            @(posedge clk);
            div_en = 1'b1;
            @(posedge clk);
            div_en = 1'b0;

            wait(Div_Complete == 1'b1);
            got_Q   = Quotient;
            got_R   = Remainder;
            got_inv = Division_Invalid;
            got_cyc = Cycles_Used;

            wait(Base_Complete == 1'b1);

            if (t_divisor != 0) begin
                exp_Q = t_dividend / t_divisor;
                exp_R = t_dividend % t_divisor;
            end
            else begin
                exp_Q = 0;
                exp_R = 0;
            end

            // Check VLNPD correctness
            if (got_Q !== exp_Q || got_R !== exp_R ||
                ((t_divisor == 0) !== got_inv)) begin
                fail_cnt = fail_cnt + 1;
                $display("[FAIL] VLNPD: %0d / %0d | Exp Q=%0d R=%0d | Got Q=%0d R=%0d Inv=%b",
                         t_dividend, t_divisor, exp_Q, exp_R, got_Q, got_R, got_inv);
            end
            // Cross-check baseline when Divisor != 0
            else if (t_divisor != 0 && (Base_Quotient !== exp_Q || Base_Remainder !== exp_R)) begin
                fail_cnt = fail_cnt + 1;
                $display("[FAIL] BASELINE: %0d / %0d | Exp Q=%0d R=%0d | Got Q=%0d R=%0d",
                         t_dividend, t_divisor, exp_Q, exp_R, Base_Quotient, Base_Remainder);
            end
            else begin
                pass_cnt        = pass_cnt + 1;
                total_vl_cycles = total_vl_cycles + got_cyc;
                total_bs_cycles = total_bs_cycles + Base_Cycles;
                if (got_cyc < min_vl_cycles) min_vl_cycles = got_cyc;
                if (got_cyc > max_vl_cycles) max_vl_cycles = got_cyc;

                if (verbose)
                    $display("PASS: %0d / %0d | Q=%0d R=%0d | VLNPD=%0d cyc vs Fixed=%0d cyc",
                             t_dividend, t_divisor, got_Q, got_R, got_cyc, Base_Cycles);
            end

            wait(Div_Complete == 1'b0 && Base_Complete == 1'b0);
        end
    endtask

    integer          idx;
    reg [WIDTH-1:0]  rand_a, rand_b;

    initial begin
        $dumpfile("vlndp.vcd");
        $dumpvars(0, NPD_Ultra_Smart_TB);

        clk = 0; rst = 1; div_en = 0; Dividend = 0; Divisor = 0;
        #20 rst = 0;
        @(posedge clk);

        $display("=================================================================");
        $display(" VLNPD vs Fixed-Latency Baseline Comparative Verification");
        $display("=================================================================");

        // Directed & Corner Cases
        run_test(10, 2, 1'b1);
        run_test(100, 3, 1'b1);
        run_test(500, 15, 1'b1);
        run_test(1147483648, 2, 1'b1);
        run_test(2000000000, 500, 1'b1);
        run_test(2147483649, 2, 1'b1);
        run_test(1073741824, 2, 1'b1);
        run_test(100, 100, 1'b1); // Equal
        run_test(5, 10, 1'b1);    // Dividend < Divisor
        run_test(0, 50, 1'b1);    // Zero Dividend
        run_test(100, 0, 1'b1);   // Divide by Zero
        run_test(100, 1, 1'b1);   // Divide by 1

        // 100 Randomized Workload Vectors (mixed 8/16/32-bit magnitudes)
        for (idx = 0; idx < 100; idx = idx + 1) begin
            case (idx % 3)
                0: begin
                    rand_a = $urandom(seed) & 32'h0000_FFFF;
                    rand_b = ($urandom(seed) & 32'h0000_00FF) | 32'd1;
                end
                1: begin
                    rand_a = $urandom(seed);
                    rand_b = ($urandom(seed) & 32'h0000_FFFF) | 32'd1;
                end
                default: begin
                    rand_a = $urandom(seed);
                    rand_b = $urandom(seed) | 32'd1;
                end
            endcase
            run_test(rand_a, rand_b, 1'b0);
        end

        $display("=================================================================");
        $display(" Verification Summary: PASS=%0d, FAIL=%0d", pass_cnt, fail_cnt);
        $display(" Cycles Stats (All %0d tests):", pass_cnt);
        $display("   Fixed Baseline Avg : %0.2f cycles", (1.0 * total_bs_cycles) / pass_cnt);
        $display("   VLNPD_Std Avg      : %0.2f cycles (min=%0d, max=%0d)",
                 (1.0 * total_vl_cycles) / pass_cnt, min_vl_cycles, max_vl_cycles);
        $display("   Measured Speedup   : %0.2fx", (1.0 * total_bs_cycles) / total_vl_cycles);
        $display("=================================================================");
        if (fail_cnt != 0) $fatal(1, "VLNPD verification failed!");
        $finish;
    end

endmodule
