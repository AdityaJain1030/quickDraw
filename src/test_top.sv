module test_top(
        input logic Clk,
        input logic reset_rtl_0,
        output logic [7:0] hex_segA,
        output logic [7:0] hex_segB
    );
    parameter n = 4;
    parameter k = 3;
    parameter s = 1;
    parameter N = 4;
    
    logic           reset, ce;
    logic           conv_ready;
    logic [2*N:0] conv_output [(n-k+1)*(n-k+1)];
    assign reset = reset_rtl_0;
    assign ce = 1'b1;
    assign hex_segA = {8{conv_ready}};
    always_comb begin
        for (int i = 0; i < 8; i++) begin
            hex_segB[i] = conv_output[i][1];
        end
    
    end
    convolver2 #(.n(n), .k(k), .s(s), .N(N)) DUT(.clk(Clk), .*);
    
    
endmodule
