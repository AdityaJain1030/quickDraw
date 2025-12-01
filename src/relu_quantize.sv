
// quantized into 4 bits
module relu_quantize #(
    parameter N = 9)
    (
        input logic clk, ce, reset,
        input logic [N-1:0] din_relu,
        output logic [3:0] dout_relu
    );
    logic [3:0] d;
    assign d = (din_relu[N-1] == 1'b1) ? 4'h0 :  // clamp to 0, 7 and applying RELU
                (din_relu > 7) ? 4'h7 : din_relu[3:0];  // if din_relu[N-1] != 1'b1, then must be positive number. So we can do normal nsigned comparison
    always_ff @(posedge clk) begin
        if (reset)
            dout_relu <= '0;
        else if (ce)
            dout_relu <= d;
    end
    
    
    
endmodule
