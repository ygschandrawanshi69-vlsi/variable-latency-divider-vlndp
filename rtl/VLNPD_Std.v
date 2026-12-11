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
    localparam CNT_W = $clog2(WIDTH + 1);
    localparam LZD_W = $clog2(2 * WIDTH + 1);

    // Sequential State Registers
    reg [(2*WIDTH)-1:0] R;
    reg [CNT_W:0]       count;
    reg [LZD_W-1:0]     L_D;

    // Shared Leading Zero Detector Wiring
    reg  [(2*WIDTH)-1:0] clz_input;
    wire [LZD_W-1:0]     L_R;

    // Combinational Next-State Datapath Signals
    reg signed [LZD_W:0] shift_diff;
    reg [CNT_W-1:0]      actual_shift;
    reg [CNT_W:0]        rem_cycles;
    reg [(2*WIDTH)-1:0]  R_shifted;
    reg [WIDTH:0]        temp_sub;
    reg [(2*WIDTH)-1:0]  R_next;

    // =========================================================================
    // 1. Architecture (Shared LZD / CLZ Unit)
    // =========================================================================
    always @(*) begin
        if (count == 0)
            clz_input = {Divisor, {WIDTH{1'b0}}};
        else
            clz_input = R;
    end

    CountLeadingZeros #(
        .WIDTH(2*WIDTH)
    ) clz_inst (
        .Data_In (clz_input),
        .Count   (L_R)
    );

    // =========================================================================
    // 2. Combinational Dynamic Shift & Non-Performing Subtraction
    // =========================================================================
    always @(*) begin
        shift_diff = $signed({1'b0, L_R}) - $signed({1'b0, L_D});

        if (shift_diff <= 0)
            actual_shift = {{(CNT_W-1){1'b0}}, 1'b1};
        else
            actual_shift = shift_diff[CNT_W-1:0];

        rem_cycles = (WIDTH + 1) - count;
        if ({{1'b0}, actual_shift} > rem_cycles)
            actual_shift = rem_cycles[CNT_W-1:0];

        R_shifted = R << actual_shift;
        temp_sub  = {1'b0, R_shifted[(2*WIDTH)-1:WIDTH]} - {1'b0, Divisor};

        R_next = R_shifted;
        if (!temp_sub[WIDTH]) begin
            R_next[(2*WIDTH)-1:WIDTH] = temp_sub[WIDTH-1:0];
            R_next[0]                 = 1'b1;
        end
        else begin
            R_next[0]                 = 1'b0;
        end
    end

    // =========================================================================
    // 3. Variable-Latency Sequential Control & Single-Cycle Pre-Checks
    // =========================================================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            R                <= {(2*WIDTH){1'b0}};
            count            <= {(CNT_W+1){1'b0}};
            Div_Complete     <= 1'b0;
            Quotient         <= {WIDTH{1'b0}};
            Remainder        <= {WIDTH{1'b0}};
            Cycles_Used      <= {CNT_W{1'b0}};
            L_D              <= {LZD_W{1'b0}};
            Division_Invalid <= 1'b0;
        end
        else begin
            // --- INITIALIZATION & PRE-CHECKS ---
            if (count == 0) begin
                Div_Complete     <= 1'b0;
                Division_Invalid <= 1'b0;

                if (div_en) begin
                    Cycles_Used <= {{(CNT_W-1){1'b0}}, 1'b1};

                    // Optimization 1: Divide by Zero
                    if (Divisor == {WIDTH{1'b0}}) begin
                        Quotient         <= {WIDTH{1'b0}};
                        Remainder        <= {WIDTH{1'b0}};
                        Division_Invalid <= 1'b1;
                        Div_Complete     <= 1'b1;
                    end

                    // Optimization 2: Divide by 1
                    else if (Divisor == {{(WIDTH-1){1'b0}}, 1'b1}) begin
                        Quotient     <= Dividend;
                        Remainder    <= {WIDTH{1'b0}};
                        Div_Complete <= 1'b1;
                    end

                    // Optimization 3: Divisor > Dividend
                    else if (Divisor > Dividend) begin
                        Quotient     <= {WIDTH{1'b0}};
                        Remainder    <= Dividend;
                        Div_Complete <= 1'b1;
                    end

                    // Optimization 4: Divisor == Dividend
                    else if (Divisor == Dividend) begin
                        Quotient     <= {{(WIDTH-1){1'b0}}, 1'b1};
                        Remainder    <= {WIDTH{1'b0}};
                        Div_Complete <= 1'b1;
                    end

                    // Normal Case: Capture L_D and start dynamic shift loop
                    else begin
                        L_D   <= L_R;
                        R     <= {{WIDTH{1'b0}}, Dividend};
                        count <= {{CNT_W{1'b0}}, 1'b1};
                    end
                end
            end

            // --- MAIN ITERATIVE LOOP ---
            else if (count <= WIDTH[CNT_W:0]) begin
                Cycles_Used <= Cycles_Used + {{(CNT_W-1){1'b0}}, 1'b1};
                R           <= R_next;
                count       <= count + {1'b0, actual_shift};
            end

            // --- DONE ---
            else begin
                Quotient     <= R[WIDTH-1:0];
                Remainder    <= R[(2*WIDTH)-1:WIDTH];
                Div_Complete <= 1'b1;
                count        <= {(CNT_W+1){1'b0}};
            end
        end
    end

endmodule
