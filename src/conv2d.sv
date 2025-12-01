
// we assume c_in = 1
/*


Instead of parallel we will do 1 whole filter at a time until we reach the matrix multiplication

*/
module convolution #(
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


/*

We plan to stream in the weights

assume padding of 1 and stride of 1
*/


module convolver2 #(
    parameter n = 4,
    parameter k = 3,
    parameter s = 1,
    parameter N = 4 // data witdth
)(
    input       logic           clk, reset, ce,
    output      logic           conv_ready,
    output      logic [2*N:0]   conv_output [(n-k+1)*(n-k+1)]  
    //output      logic  [31:0]   conv_output
);

    logic [n-1:0] image_rf [n];       // 32 x32, 32 rows, 32 columns, each stores 1 pixel rememebr!, BUTNOW WE WILL CHANGE IT TO BE THE ONEWITH PADDING
    
    logic [N-1:0] kernel_weights [k*k];     // 9 kernels
    
//    logic [n-3:0] temp_image [n-2];     // image we will now load from the .txt or COE file. BEOFRE PADDING
    
//    always_ff @(posedge clk) begin
    
    
//    end
    
    // change readmemh to readmemb accoridnly and vice versa
    // actual image test vector
//    initial begin
//        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/input_image_startfilter1_test.txt", image_rf);
//        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/conv_filter1.txt", kernel_weights);
//    end
    
    
    // smaller test vectors
    initial begin
        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/test5_img.txt", image_rf);
        $readmemh("C:/Users/NODDL/quickDraw/test_vectors/test5_kernel.txt", kernel_weights);
    end
    
    logic [31:0] counter;
    logic [3:0] kernel_counter;        // counts one convolve/ one 3x3 applied to 3x3 area
    logic [$clog2((n-k+1)*(n-k+1))-1:0] conv_counter;           // TODO: essenitally counts how many complete convolutions we have peprformed
    logic [31:0] col, row;  // specifies which column and row we are on for top left of kernel
    
    logic [2*N:0] temp_output [(n-k+1)*(n-k+1)];
    
    // for testing WNS and syntheiss
    always_comb begin
        for (int i = 0; i < (n-k+1)*(n-k+1); i++) begin
            conv_output[i] = temp_output[i];
        end
    
    end
    
    
    
    logic [2*N:0] temp [k*k+1];
    
    always_ff @(posedge clk) begin
        if (reset) begin
            counter <= '0;
            conv_counter <= '0;
            conv_ready <= 1'b0;
            kernel_counter <= '0;
            col <= '0;
            row <= '0;
        end
        else if (ce) begin
            // since we write into temp_output register here, we need to "wait" an extra cycle
            // since for k = 3, when kernel_counter = 8, we have finished only 8, we need to wait until 9
            /*
                once we have completed 9 then we are good to go
            */
            if (kernel_counter == k * k) begin
                if (col < n-k) begin
                    col <= col + 1;
                end
                else begin
                    col <= '0;
                    if (row < n-k) begin
                        row <= row + 1;
                    end 
                    else begin // we have finished the convlutin! was on last row and last col and finisehd the current kernel!
                        // finished???
                        
                    end
                end
                // done with one convolution
                conv_counter <= conv_counter + 1;
                temp_output[conv_counter] <= temp[k*k];
                kernel_counter <= '0;
            end
            else begin
                kernel_counter <= kernel_counter + 1;
            end
            
            if ((conv_counter == (n-k+1)*(n-k+1) - 1) && (kernel_counter == k * k)) begin
                conv_ready = 1'b1;
            end
            else begin
                conv_ready = 1'b0;
            end
            
        end
    end
    
    
    
    
    
    
    (* DONT_TOUCH = "yes" *)
    logic [k-1:0] inputs_a [k];
    assign temp[0] = '0;
    // logic for each kernel
    always_comb begin
        for (int i = 0; i < k; i++) begin
            for (int j = 0; j < k; j++) begin
                inputs_a[i][j] = image_rf[i+row][j+col];
            end
        end
    end
    
    (* DONT_TOUCH = "yes" *)
    generate
        genvar i;
        for (i = 0; i < k * k; i++) begin
            mac_unit_cheat #(.N(4)) mac_cheat(
                .clk(clk),
                .ce(ce),
                .a(inputs_a[i/k][i%k]),
                .b(kernel_weights[i]),
                .c(temp[i]),
                .mac_out(temp[i+1])
            );
        
        end
    
    endgenerate
    




endmodule
