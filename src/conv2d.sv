module convolve_top(
    input logic Clk,
    input logic reset_rtl_0,
    output logic [7:0] hex_segA,
    output logic [7:0] hex_segB
);
    
    localparam n = 4;
    localparam k = 3;
    localparam f = 1;
    localparam N = 4;
    localparam p = 1;
    localparam W_MEMFILE = "C:/Users/NODDL/quickDraw/test_vectors/conv_test/synth_test/conv_weights.txt";
    localparam B_MEMFILE = "C:/Users/NODDL/quickDraw/test_vectors/conv_test/synth_test/conv_bias.txt";
    
    
    logic           img_in_ready;
    logic           conv_valid;
    logic [N-1:0]   layer_output [n*n];
    
    logic [n-1:0] img_in [n];
    
    initial begin
        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/conv_test/synth_test/conv_input.txt", img_in);
    end
    
    
    (* DONT_TOUCH = "yes" *)
    convolver2 #(.n(n), .k(k), .f(f), .N(N), .p(p), .W_MEMFILE(W_MEMFILE), .B_MEMFILE(B_MEMFILE)) DUT (
        .clk(Clk),
        .rst(reset_rtl_0),
        .ce(1'b1),
        .img_in(img_in),
        .img_in_valid(1'b1),
        .img_in_ready,
        .conv_ready(1'b1),
        .conv_valid,
        .layer_output(layer_output)
    );


endmodule






/*

We plan to stream in the weights

assume padding of 1 and stride of 1

we combine the ReLU with convolver as it stacks nicely with it

*/


module convolver2 #(
    parameter n = 32,    // n x n is input image/activation size
    parameter k = 3,    // k x k is kernel dimension (assume only square kernels)
    parameter f = 32,   // number of filters/out channels, we assume only one input channel
    parameter N = 4,  // data witdth
    parameter p = 1,    // padding, assumed to be 1
    parameter W_MEMFILE,
    parameter B_MEMFILE
)(
    input       logic           clk, rst, ce,
    input       logic [n-1:0]   img_in [n],
    input       logic           img_in_valid,
    output      logic           img_in_ready,   // convolver ready to accept a image
    
//    input       logic           next_stage_ready,   // next stage is ready to accept or is not (i.e. ready to accept next filter). i.e. wh
//                                                    //when pool is ready. We will put ReLU in the convolver
//    output      logic           next_stage_valid,   // we are currnelty valid for next stage filter
    
    input       logic           conv_ready,     // whether or not the next stage is ready to accept a convolution          
    output      logic           conv_valid,
    output      logic [N-1:0]   layer_output [n*n]  
);

    
    /*
        Similar state to matrix mult. Look at that for reference on what each state does
        IDLE: Waiting on input/can take in input image (32x32)
        IDLE_C: We enter this state as a buffer. Basically we are ready to perform another convolution on ANOTHER FILTER
                we will re etner this state each time we are finsihed with a filter and have another one left to go
                
                
        // we do not have a load bias stage. It is in the convolving stage??
        // basically we will incrememnt the address each time our next state is convolving
        // and we will be convlign 32x32 times
        
        // we directly ReLU after adding the BIAS. The reason being is that more efficient and I beleive less fanout
        
        // notice we do not perofrm full convoltion of 32x32 before applying ReLU. This is because then we wuld ahve to spend extra registers storing
        // th einternals which we do not want
        // we will repeat the convolving and ADD_BIAS state until we have ouptutted all pixels!
        
        // we MUST send data when both ready and valid are asserted. THis is a RULE we enforce
        
        ADD_BIAS, we add the bias after convolving for one pixel output
        RELU: Performs RELU (takes onen cycle) since only 1 register of Relu which si resued
        RELU2: Saves the output of relu into another register
        OUT_VALID: Our output for this filter is valid. We check if we need to do more filters or not. If not then we progresss to clean up stage
    
    */


    typedef enum logic [3:0] {IDLE, IDLE_C, LOAD_WEIGHT, CONVOLVING, ADD_BIAS, RELU1, RELU2, OUT_VALID, CLEANUP} state;
    
    state state_c, state_n;
    
    // counters for each state
    // note initial desing had kernel stuff so no need for counter for that state, here we use _s as mean state counter
    
    logic [$clog2(k*k)-1:0]             load_weight_counter_s;
    
//    logic [31:0] counter; doesnt seem to eb used?
    
    // this is bascially our convolivng state couunter
    logic [$clog2((n+2*p-k+1)*(n+2*p-k+1))-1:0] conv_counter;           // TODO: essenitally counts how many complete convolutions we have peprformed
    
    
    // our coutner for our CONVOVLING STATE
    logic [3:0] kernel_counter;        // counts one convolve/ one 3x3 applied to 3x3 area
    
    
    // vairables/counters
    logic [31:0] col, row;  // specifies which column and row we are on for top left of kernel
    
    logic [$clog2(f)-1:0] num_filters_counter;  // couutner of number of filters
    
    
    // state logic
    always_ff @(posedge clk) begin
        if (rst) begin
            state_c <= IDLE;
        end
        else begin
            state_c <= state_n;
        end
    end
    
    always_comb begin
        state_n = state_c;
        case (state_c) 
            IDLE: begin
                if (img_in_valid) begin
                    state_n = IDLE_C;
                end
            end
            IDLE_C: begin
                state_n = LOAD_WEIGHT;
            end
            LOAD_WEIGHT: begin
                if (load_weight_counter_s == k*k-1) begin
                    state_n = CONVOLVING;
                end
            end
            CONVOLVING: begin
                if (kernel_counter == k*k-1) begin
                    state_n = ADD_BIAS;
                end
            end
            ADD_BIAS: begin // don't need an extra and statemetn for kenrle_counter == k*k since we are in the ADD_BIAS state so mus =t be true
                state_n = RELU1;
            end
            RELU1: state_n = RELU2;
            RELU2: begin
                // if we have processed/created all 32x32 pixels for POOL to TAKE IN
                if (conv_counter == (n+2*p-k+1)*(n+2*p-k+1) - 1) begin
                    state_n = OUT_VALID;
                end
                else begin
                    state_n = CONVOLVING;
                end  
            end
            OUT_VALID: begin
                if (conv_ready) begin
                    if (num_filters_counter == f-1) begin
                        state_n = CLEANUP;
                    end
                    else begin
                        state_n = IDLE_C;
                    end
                end
            end
            CLEANUP: begin
                state_n = IDLE;
            end
        endcase
    
    
    end
    
    
    
    always_ff @(posedge clk) begin
        if (rst) begin
            load_weight_counter_s <= '0;   
        end
        else if (state_c == LOAD_WEIGHT) begin
            load_weight_counter_s <= load_weight_counter_s + 1;
        end
        else begin
            load_weight_counter_s <= '0;
        end
    end
    
    always_ff @(posedge clk) begin
        if (rst) begin
            num_filters_counter <= '0;
        end
        else if (state_c == OUT_VALID && state_n == IDLE_C) begin
            num_filters_counter <= num_filters_counter + 1;
        end
        else if (state_c == CLEANUP) begin
            num_filters_counter <= '0;
        end
    end
    
    // kernel counter
    always_ff @(posedge clk) begin
        if (rst) begin
            kernel_counter <= '0;
        end
        else if (state_c == CONVOLVING) begin
            kernel_counter <= kernel_counter + 1;
        end
        else begin
            kernel_counter <= '0;       // otherwise rst the kernel couunter since we are done using it!
        end
    end
    
    always_ff @(posedge clk) begin
        if (rst) begin
            conv_counter <= '0;
        end
        else if (state_c == RELU2) begin
            conv_counter <= conv_counter + 1;
        end
        else if (state_c == CLEANUP) begin
            conv_counter <= '0;
        end
    
    end
    
    
    // BRAM stuff
    localparam W_ADDR_W = $clog2(k*k*f);
    
    logic [W_ADDR_W-1:0] w_addr;
    always_ff @(posedge clk) begin
        if (rst) begin
            w_addr <= '0;
        end
        else if (state_n == LOAD_WEIGHT) begin
            w_addr <= w_addr + 1;
        end
        else if (state_c == CLEANUP) begin
            w_addr <= '0;
        end
    end
    
    logic [N-1:0] kernel_weight_mem;
    
    
    logic [N-1:0] bias_weight_mem;
    custom_bram #(.ADDR_W(W_ADDR_W), .DATA_W(N), .MEMFILE(W_MEMFILE)) w_bram (
                   .clk(clk),
                   .en(1'b1),
                   .addr(w_addr),
                   .dout(kernel_weight_mem)
    );

    custom_bram #(.ADDR_W($clog2(f)), .DATA_W(N), .MEMFILE(B_MEMFILE)) b_bram (
                   .clk(clk),
                   .en(1'b1),
                   .addr(num_filters_counter),  // we can use the num_filters_coutner to direclty address, since num filters will be ready long concovlign finsihes so 1 clock cycles def up
                   .dout(bias_weight_mem)
    );


//    BRAM_conv_w w_bram (
//                    .clka(clk),
//                    .addra(w_addr),
//                    .ena(1'b1),
//                    .douta(kernel_weight_mem)
//    );
    
//    BRAM_conv_b b_bram (
//            .clka(clk),
//            .addra(num_filters_counter),
//            .ena(1'b1),
//            .douta(bias_weight_mem)
        
//    );
    

    
    // bias since we only have 32 filters, so we only have 32 9 bit bias.... no need to increase 
    //
    // this was giving the error????
//    logic [N-1:0] bias_regs [f];    // number of bias registers
//    initial begin
//        $readmemb(B_MEMFILE, bias_regs);
//    end
    
    logic [N-1:0] kernel_weights [k*k];     // 9 kernels
    
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < k *k; a++) begin
                kernel_weights[a] <= '0;
            end
        end else if (state_c == LOAD_WEIGHT) begin
            kernel_weights[load_weight_counter_s] <= kernel_weight_mem;
        end
    end
    
    
    
    // row and col logic
    always_ff @(posedge clk) begin
        if (rst) begin
            row <= '0;
            col <= '0;
        end
        else if (state_c == ADD_BIAS) begin // each time we go in the convolinv staeg we start at a new "top left". we do this for the WHOLE IMAGE!
            if (col < n+2*p-k) begin
                    col <= col + 1;
            end
            else begin
                col <= '0;
                if (row < n+2*p-k) begin
                    row <= row + 1;
                end
            end
        end
        else if (state_c == CLEANUP || state_c == IDLE_C) begin
            row <= '0;
            col <= '0;
        end
    end
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    // will be actual image that we will be working with
    // we assume padding of 1
    // so if 32x32 image_in we have 34x34 image_rf
    logic [n+(2*p)-1:0] image_rf [n+(2*p)];       // 32 x32, 32 rows, 32 columns, each stores 1 pixel rememebr!, BUTNOW WE WILL CHANGE IT TO BE THE ONEWITH PADDING
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < n + (2*p); a++) begin
                image_rf[a] <= '0;
            end
        end
        else if ((state_c == IDLE) && img_in_valid) begin
            for (int a = 0; a < n + (2*p); a++) begin
                for (int b = 0; b < n + (2*p); b++) begin
                    automatic int temp1 = a - p;
                    automatic int temp2 = b - p;
                    if (temp1 < 0 || temp1 >= n || temp2 < 0 || temp2 >= n) begin
                        image_rf[a][b] <= 1'b0;
                    end
                    else begin
                        image_rf[a][b] <= img_in[temp1][temp2];
                    end
                end
            end
        end
    end
    
    
    
    
    
    (* DONT_TOUCH = "yes" *)
    // this is the temporary output from a single kxk convolution on a kxk area. Note all these are registered. taking temp[k*k] will give
    // us the value we need to use for bias and ReLU
    logic signed [2*N:0] temp [k*k+1];
    // inputs for the current kxk window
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
    // 
    generate
        genvar i;
        for (i = 0; i < k * k; i++) begin
            // mac "cheat" since we are "cheating" by not needing to use DSPs actually and only needing to use a compartor
            mac_unit_cheat #(.N(4)) mac_cheat(
                .clk(clk),
                .ce((state_c == CONVOLVING)),
                .a(inputs_a[i/k][i%k]),
                .b(kernel_weights[i]),
                .c(temp[i]),
                .mac_out(temp[i+1])
            );
        
        end
    
    endgenerate
    
    
    // add the bias
    logic signed [2*N:0] temp_bias_out;
    always_ff @(posedge clk) begin
        if (rst) begin
            temp_bias_out <= '0;
        end
        else if (state_c == ADD_BIAS) begin
            temp_bias_out <= $signed(bias_weight_mem) + temp[k*k];
        end
    end
    
    logic [3:0] temp_relu_out;
    // ReLU part
    relu_quantize #(2*N+1) relu_unit (.clk(clk), .ce(state_c == RELU1), .din_relu(temp_bias_out), .dout_relu(temp_relu_out));
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < n*n; a++) begin
                layer_output[a] <= '0;
            end
        end else if (state_c == RELU2) begin
            layer_output[conv_counter] <= temp_relu_out;
        end
    
    end
    
    // outputs are assgined
    assign conv_valid = (state_c == OUT_VALID);
    assign img_in_ready = (state_c == IDLE);
    
    
    /*
    
        FOR TESTING ONLY
    
    */
    
    logic [2*N:0] raw_conv_output [(n+2*p-k+1)*(n+2*p-k+1)];
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < (n-k+1)*(n-k+1); a++) begin
                raw_conv_output[a] <= '0;
            end
        end
        else if (state_c == ADD_BIAS) begin
            raw_conv_output[conv_counter] <= temp[k*k];
        end
    end
    
    
   
    
    logic [2*N:0] conv_bias_out [(n+2*p-k+1)*(n+2*p-k+1)];
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < (n-k+1)*(n-k+1); a++) begin
                conv_bias_out[a] <= '0;
            end
        end
        else if (state_c == RELU1) begin
            conv_bias_out[conv_counter] <= temp_bias_out;
        end
    end
    
    
    
     /*
    
    END OF FOR TESTING ONLY
    
    */

endmodule
