// we assume c_in = 1
/*


Instead of parallel we will do 1 whole filter at a time until we reach the matrix multiplication

*/
module cnn_engine #(
    parameter n = 4,
    parameter k = 3,
    parameter s = 1,
    parameter N = 4, // data witdth
    parameter c_out = 32    // number of output filter channels
)(
    input       logic           clk, reset, ce,
    output      logic           convolution_ready,
    output      logic [3:0]     relu_output_test [(n-k+1)*(n-k+1)]
);
    // try to see if we can make 32 register files
    typedef enum logic [3:0] {READY, LOADING_WEIGHTS, CONVOLVING, RELU, POOL, MULTIPLY, FINISHED} model_state;
    
    logic [$clog2(c_out)-1:0] convolving_counter;   // we incrememnt the counter once the full image has been convolved!
                                                    // move to next state when conv_ready
    logic [2*N:0]             conv_output [(n-k+1)*(n-k+1)];    // output from intermediate stage, will store in register
    
    logic [3:0]               relu_output [(n-k+1)*(n-k+1)];
    // output of RELU is 4 bit number still (2's complement) We clamped it to 0-7 however
    
    
    always_comb begin
        for (int i = 0; i < (n-k+1)*(n-k+1); i++) begin
            relu_output_test[i] = relu_output[i];
        end
    
    end
    
    logic [$clog2(c_out)-1:0] pool_counter;
    logic [$clog2(c_out)-1:0] multiply_counter;
    
    
    
    convolver2 #(.n(n),
                 .k(k),
                 .s(s),
                 .N(N)) TEST1 
                 ( .clk(clk), 
                   .reset(reset),
                   .ce(ce),
                   .conv_ready(convolution_ready),
                   .conv_output(conv_output)  
                 );
    
    
    // note that RELU is clocked, we generate parallel ReLU's
    generate
        genvar i;
        for (i = 0; i < (n-k+1)*(n-k+1); i++) begin
            relu_quantize #(.N(2*N+1)) relu (.clk(clk), .ce(ce), .reset(reset),
                                .din_relu(conv_output[i]),
                                .dout_relu(relu_output[i])
                                );
        end
    endgenerate
    
    
    model_state state_c, state_n;   // current state, next state
    
    
    
    
    
    
    
    
    
endmodule