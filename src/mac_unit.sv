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



module mac_unit_cheat #(parameter N = 4)(
    input   logic   clk, ce, reset,
    input   logic   a, 
    input   logic [N-1:0] b,
    input   logic [2*N:0] c, 
    output  logic [2*N:0] mac_out
);
    logic [(2*N):0] d, q;
    
    always_ff @(posedge clk) begin
        if (reset)
            q <= '0;
        else if (ce)
            q <= d;
    end
    assign d = (a == 1'b1 ? {{(N+1){b[N-1]}}, b} : '0) + c;
    assign mac_out = q;




endmodule
