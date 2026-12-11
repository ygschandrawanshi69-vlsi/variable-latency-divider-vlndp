//==============================================================================
// Testbench   : NPD_Ultra_Smart_TB
// Project     : Variable Latency Non-Performing Divider (VLNPD)
// Author      : Yogesh Chandrawanshi (ygschandrawanshi69@gmail.com)
// Description : Self-checking testbench validating normal division cases, large
//               operands, early-exit corner cases, and cycle count tracking
//               against behavioral golden arithmetic.
//==============================================================================

`timescale 1ns / 1ps

module NPD_Ultra_Smart_TB;

    // 1. Parameter for Width
    parameter WIDTH = 32;

    // 2. Signals
    reg              clk, rst, div_en;
    reg  [WIDTH-1:0] Dividend, Divisor;

    wire [WIDTH-1:0] Quotient, Remainder;
    wire             Division_Invalid;
    wire             Div_Complete;
    wire [$clog2(WIDTH+1)-1:0] Cycles_Used;

    integer pass_cnt = 0;
    integer fail_cnt = 0;

    // 3. Instantiate the Modular DUT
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

    // 4. Clock Generation (100 MHz / 10 ns period)
    always #5 clk = ~clk;

    // 5. Self-Checking Verification Task
    task run_test;
        input [WIDTH-1:0] t_dividend;
        input [WIDTH-1:0] t_divisor;

        reg [WIDTH-1:0] exp_Q;
        reg [WIDTH-1:0] exp_R;
        begin
            // A. Setup Inputs
            Dividend = t_dividend;
            Divisor  = t_divisor;

            // B. Pulse Enable (Sync with clock)
            @(posedge clk);
            div_en = 1;
            @(posedge clk);
            div_en = 0;

            // C. Wait for completion
            wait(Div_Complete == 1);

            // D. Calculate Expected Result (Golden Model)
            if (t_divisor != 0) begin
                exp_Q = t_dividend / t_divisor;
                exp_R = t_dividend % t_divisor;
            end
            else begin
                exp_Q = 0;
                exp_R = 0;
            end

            // E. Compare and Display
            if (Quotient !== exp_Q || Remainder !== exp_R) begin
                fail_cnt = fail_cnt + 1;
                $display("FAILED: %0d / %0d", t_dividend, t_divisor);
                $display("  Exp: Q=%0d R=%0d", exp_Q, exp_R);
                $display("  Got: Q=%0d R=%0d", Quotient, Remainder);
            end
            else begin
                pass_cnt = pass_cnt + 1;
                $display("PASS: %0d / %0d | Q=%0d R=%0d | Invalid=%b | Cycles: %0d",
                         t_dividend, t_divisor, Quotient, Remainder, Division_Invalid, Cycles_Used);
            end

            // F. Reset Handshake
            wait(Div_Complete == 0);
        end
    endtask

    // 6. Main Test Sequence
    initial begin
        $dumpfile("vlndp.vcd");
        $dumpvars(0, NPD_Ultra_Smart_TB);

        clk = 0; rst = 1; div_en = 0; Dividend = 0; Divisor = 0;

        // Reset
        #20 rst = 0;
        @(posedge clk);

        $display("------------------------------------------------------------");
        $display(" Starting Variable Latency Divider (VLNPD) Verification");
        $display("------------------------------------------------------------");

        // Small numbers
        run_test(10, 2);
        run_test(100, 3);

        // Medium / Large numbers
        run_test(500, 15);
        run_test(1147483648, 2);
        run_test(2000000000, 500);
        run_test(2147483649, 2);
        run_test(1073741824, 2);

        // Edge / Corner Cases (Single-cycle Pre-checks)
        run_test(100, 100); // Equal operands
        run_test(5, 10);    // Dividend < Divisor
        run_test(0, 50);    // Zero Dividend
        run_test(100, 0);   // Divide by Zero
        run_test(100, 1);   // Divide by 1

        $display("------------------------------------------------------------");
        $display(" Summary: PASS=%0d, FAIL=%0d", pass_cnt, fail_cnt);
        $display("------------------------------------------------------------");

        #20 $finish;
    end

endmodule
