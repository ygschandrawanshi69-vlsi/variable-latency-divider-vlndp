//==============================================================================
// Module      : CountLeadingZeros
// Project     : Variable Latency Non-Performing Divider (VLNPD)
// Author      : Yogesh Chandrawanshi (ygschandrawanshi69@gmail.com)
// Description : Parameterized combinational Leading Zero Detector (CLZ) using
//               priority-scan MSB-to-LSB encoding for dynamic shift computation.
//==============================================================================

`timescale 1ns / 1ps

module CountLeadingZeros #(
    parameter WIDTH = 32
) (
    input  wire [WIDTH-1:0]            Data_In,
    output reg  [$clog2(WIDTH+1)-1:0]  Count
);
    localparam CNT_W = $clog2(WIDTH + 1);
    integer i;
    reg     found;

    always @(*) begin
        Count = WIDTH[CNT_W-1:0]; // Default if Data_In is 0
        found = 1'b0;

        // Scan from MSB down to LSB
        for (i = WIDTH - 1; i >= 0; i = i - 1) begin
            if (Data_In[i] == 1'b1 && found != 1'b1) begin
                Count = WIDTH[CNT_W-1:0] - 1 - i[CNT_W-1:0];
                found = 1'b1;
            end
        end
    end

endmodule
