//==============================================================================
// Module      : VLNPD_Std
// Project     : Variable Latency Non-Performing Divider (VLNPD)
// Author      : Yogesh Chandrawanshi (ygschandrawanshi69@gmail.com)
// Description : Parameterized unsigned integer divider combining a shared
//               Leading Zero Detector (CountLeadingZeros), dynamic bit-shift
//               skipping (S = L_R - L_D), non-performing subtraction, and
//               single-cycle corner-case optimizations (Divisor == 0, == 1,
//               > Dividend, and == Dividend).
//==============================================================================

`timescale 1ns / 1ps

module VLNPD_Std #(
    parameter WIDTH = 32
) (
    input  wire                        clk,
    input  wire                        rst,
    input  wire                        div_en,
    input  wire [WIDTH-1:0]            Dividend,
    input  wire [WIDTH-1:0]            Divisor,
    output reg  [WIDTH-1:0]            Remainder,
    output reg  [WIDTH-1:0]            Quotient,
    output reg                         Div_Complete,
    output reg                         Division_Invalid,
    output reg  [$clog2(WIDTH+1)-1:0]  Cycles_Used
);

    // =========================================================================
    // Internal Signals
    // =========================================================================
    reg  [(2*WIDTH)-1:0]          R;
    reg  [$clog2(WIDTH+1):0]      count;
    reg  [WIDTH:0]                temp_sub;
    reg  [(2*WIDTH)-1:0]          R_shifted;

    // Leading Zeros logic
    reg  [$clog2(2*WIDTH+1)-1:0]  L_D;
    wire [$clog2(2*WIDTH+1)-1:0]  L_R;
    reg  [(2*WIDTH)-1:0]          clz_input;

    // Shift Logic
    reg signed [$clog2(2*WIDTH+1):0] shift_diff;
    reg  [$clog2(WIDTH+1)-1:0]       actual_shift;

    // =========================================================================
    // 1. Architecture (Shared LZD / CLZ Unit)
    // =========================================================================
    always @(*) begin
        if (count == 0)
            // Init: Pad Divisor to Upper Half
            clz_input = {Divisor, {WIDTH{1'b0}}};
        else
            // Run: Check Whole R
            clz_input = R;
    end

    CountLeadingZeros #(
        .WIDTH(2*WIDTH)
    ) clz_inst (
        .Data_In (clz_input),
        .Count   (L_R)
    );

    // =========================================================================
    // 2. Variable-Latency Algorithm with Single-Cycle Pre-Checks
    // =========================================================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            R                <= 0;
            count            <= 0;
            Div_Complete     <= 0;
            Quotient         <= 0;
            Remainder        <= 0;
            Cycles_Used      <= 0;
            L_D              <= 0;
            Division_Invalid <= 0;
        end
        else begin
            // --- INITIALIZATION & PRE-CHECKS ---
            if (count == 0) begin
                Div_Complete     <= 0;
                Division_Invalid <= 0;

                if (div_en) begin
                    Cycles_Used <= 1;

                    // --- OPTIMIZATION 1: DIVIDE BY ZERO ---
                    if (Divisor == 0) begin
                        Quotient         <= 0;
                        Remainder        <= 0;
                        Division_Invalid <= 1'b1;
                        Div_Complete     <= 1'b1;
                    end

                    // --- OPTIMIZATION 2: DIVIDE BY 1 ---
                    else if (Divisor == 1) begin
                        Quotient     <= Dividend;
                        Remainder    <= 0;
                        Div_Complete <= 1'b1;
                    end

                    // --- OPTIMIZATION 3: DIVISOR > DIVIDEND ---
                    else if (Divisor > Dividend) begin
                        Quotient     <= 0;
                        Remainder    <= Dividend;
                        Div_Complete <= 1'b1;
                    end

                    // --- OPTIMIZATION 4: DIVISOR == DIVIDEND ---
                    else if (Divisor == Dividend) begin
                        Quotient     <= 1;
                        Remainder    <= 0;
                        Div_Complete <= 1'b1;
                    end

                    // --- NORMAL CASE ---
                    else begin
                        L_D   <= L_R;
                        R     <= {{WIDTH{1'b0}}, Dividend};
                        count <= 1;
                    end
                end
            end

            // --- MAIN ITERATIVE LOOP (Runs for Normal Case) ---
            else if (count <= WIDTH) begin
                Cycles_Used <= Cycles_Used + 1;

                // Calculate Dynamic Shift: S = L_R - L_D
                shift_diff = L_R - L_D;

                if (shift_diff <= 0)
                    actual_shift = 1;
                else
                    actual_shift = shift_diff;

                // Boundary Check
                if ((count + actual_shift) > (WIDTH + 1))
                    actual_shift = (WIDTH + 1) - count;

                // Dynamic Shift & Non-Performing Subtraction
                R_shifted = R << actual_shift;
                temp_sub  = {1'b0, R_shifted[(2*WIDTH)-1:WIDTH]} - {1'b0, Divisor};

                if (!temp_sub[WIDTH]) begin
                    R_shifted[(2*WIDTH)-1:WIDTH] = temp_sub[WIDTH-1:0];
                    R_shifted[0]                 = 1'b1;
                end
                else begin
                    R_shifted[0]                 = 1'b0;
                end

                R     <= R_shifted;
                count <= count + actual_shift;
            end

            // --- DONE ---
            else begin
                Quotient     <= R[WIDTH-1:0];
                Remainder    <= R[(2*WIDTH)-1:WIDTH];
                Div_Complete <= 1'b1;
                count        <= 0;
            end
        end
    end

endmodule
