

module mac_custom #(
    parameter weight_width = 4, 
    parameter data_width = 25
)
(
    input   logic   clk, rst, ce,
    input   logic signed        [weight_width-1:0] a, w,        // signed for DSP
    input   logic signed        [data_width-1:0] c_in, 
    output  logic signed        [data_width-1:0] c_out
);
    logic signed [data_width-1:0] c_q, prod_q;
    
    always @(posedge clk) begin
        if (rst) begin
            c_q <= '0;
            prod_q <= '0;
        end
        else if (ce) begin
            c_q <= c_in;
            prod_q <= (a*w); 
        end
    end
    
    assign c_out = c_q + prod_q;

endmodule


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



module mac_custom_tb;
    localparam weight_width = 4;
    localparam data_width = 25;
    
    logic   clk = 0;
    always #5 clk = ~clk;
    logic rst;
    logic        [weight_width-1:0] a, w;        // signed for DSP
    logic        [data_width-1:0] c_in, c_out;
    
    
    mac_custom #(.weight_width(weight_width), .data_width(data_width)) DUT(.*);
    
    initial begin
        rst <= 1;
        c_in <= 0;
        repeat (4) @(negedge clk);
        rst <= 0;
        a <= 4'hf;
        w <= 4'hf;
        @(negedge clk);
        a <= 4'he;
        w <= 4'h7;
        @(negedge clk);
        $finish;
    end
    
    
    
    

endmodule
