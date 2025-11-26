// simple MAC Unit

module mac_unit #(parameter N = 8)(
        input logic                 clk, reset, ce,
        input logic [N-1:0]         a, b, c,
        output  logic [N-1:0]       p
    );
    
    logic [N-1:0] c_q, prod_q;      // put the adder AFTER the flip flop, still within one clock cycle, hopefully timing DOES NOT BREAK
    
    
    always @(posedge clk) begin
        if (reset) begin
            c_q <= '0;
            prod_q <= '0;
        end
        else begin
            c_q <= c;
            prod_q <= (a*b);        // using a DSP here      
        end
    end
    
    assign p = prod_q + c_q;
    
endmodule
