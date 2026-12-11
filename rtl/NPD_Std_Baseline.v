//==============================================================================
// Module      : NPD_Std_Baseline
// Project     : Variable Latency Non-Performing Divider (VLNPD)
// Author      : Yogesh Chandrawanshi (ygschandrawanshi69@gmail.com)
// Description : Standard fixed-latency (WIDTH+1 cycle) Non-Performing Binary
//               Divider baseline used for cycle-count and LUT comparison against
//               the CLZ-accelerated VLNPD_Std architecture.
//==============================================================================

`timescale 1ns / 1ps

module NPD_Std_Baseline #(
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
    output reg  [$clog2(WIDTH+1)-1:0]  Cycles_Used
);
    reg [(2*WIDTH)-1:0]     R;
    reg [$clog2(WIDTH+1):0] count;
    reg [WIDTH:0]           temp_sub;
    reg [(2*WIDTH)-1:0]     R_shifted;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            R            <= {(2*WIDTH){1'b0}};
            count        <= {($clog2(WIDTH+1)+1){1'b0}};
            Div_Complete <= 1'b0;
            Quotient     <= {WIDTH{1'b0}};
            Remainder    <= {WIDTH{1'b0}};
            Cycles_Used  <= {($clog2(WIDTH+1)){1'b0}};
        end
        else begin
            if (count == 0) begin
                Div_Complete <= 1'b0;
                if (div_en) begin
                    Cycles_Used <= 1;
                    R           <= {{WIDTH{1'b0}}, Dividend};
                    count       <= 1;
                end
            end
            else if (count <= WIDTH) begin
                Cycles_Used <= Cycles_Used + 1;
                R_shifted    = R << 1;
                temp_sub     = {1'b0, R_shifted[(2*WIDTH)-1:WIDTH]} - {1'b0, Divisor};

                if (!temp_sub[WIDTH]) begin
                    R_shifted[(2*WIDTH)-1:WIDTH] = temp_sub[WIDTH-1:0];
                    R_shifted[0]                 = 1'b1;
                end
                else begin
                    R_shifted[0]                 = 1'b0;
                end

                R     <= R_shifted;
                count <= count + 1;
            end
            else begin
                Quotient     <= R[WIDTH-1:0];
                Remainder    <= R[(2*WIDTH)-1:WIDTH];
                Div_Complete <= 1'b1;
                count        <= 0;
            end
        end
    end

endmodule
