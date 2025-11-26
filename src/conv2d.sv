

/*

We plan to stream in the weights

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

    logic [n-1:0] image_rf [n];       // 32 x32, 32 rows, 32 columns, each stores 1 pixel rememebr!
    
    logic [N-1:0] kernel_weights [k*k];     // 9 kernels
    
    
    
    
    initial begin
        $readmemh("C:/Users/NODDL/quickDraw/test_vectors/init_image_rf.txt", image_rf);
        $readmemh("C:/Users/NODDL/quickDraw/test_vectors/init_kernel_weights.txt", kernel_weights);
    end

    
    logic [31:0] counter;
    logic [3:0] kernel_counter;        // counts one convolve/ one 3x3 applied to 3x3 area
    logic [4:0] conv_counter;           // TODO: essenitally counts how many complete convolutions we have peprformed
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
            if (kernel_counter == k * k) begin
                if (col < n-k) begin
                col <= col + 1;
                end
                else begin
                    col <= '0;
                    if (row < n-k) begin
                        row <= row + 1;
                    end 
                    else begin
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
            
            if (conv_counter == (n-k+1)*(n-k+1) - 1) begin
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







module convolver #(
    parameter n = 10,       // input dimension (n x n)
    parameter k = 3,        // kernel dimension (k x k)
    parameter s = 1,        // stride
    parameter N = 8        // data and kernel weight width
)(
    input   logic               clk,
    input   logic               ce,
    input   logic               global_rst,
    input   logic [N-1:0]       data_i,
    input   logic [N-1:0]       kernel_weights,     // TODO: CHANGE TO STREAMING
    
    
    input   logic               load_weights_en,    // enable for loading weights into the convolvler
    input   logic [$clog2(k*k)-1:0]   weights_addr,       // address of weights from BRAM or external memory
    
    output  logic [N-1:0]       conv_o,
    output  logic               valid_conv, end_conv
);

// internal register file for weights
logic [N-1:0] weights_rf [(k*k)];


// state logic (needed for loading from BRAM, etc)

typedef enum logic [1:0] {RESET, LOADING, READY, INVALID} state;

state state_c, state_n;

// register logic
always_ff @(posedge clk) begin
    if (global_rst) begin
        for (int i = 0; i < (k*k)-1; i++) begin
            weights_rf[i] <= '0;
        end
    end
    else begin if (state_c == LOADING)
        weights_rf[weights_addr] <= kernel_weights;
    end
end


// state logic

always_ff @(posedge clk) begin
    if (global_rst) begin
        state_c <= RESET;
    end
    else begin
        state_c <= state_n;
    end
end

// internal counter for loading. We assume that when we load the weights we load all at once. Otherwise invalid state
// we hold 
logic [$clog2(k*k)-1:0] counter;

always_ff @(posedge clk) begin
    if (global_rst) begin
        counter <= '0;
    end
    else if (LOADING) begin
        counter <= counter + 1;
    end

end

always_comb begin
    state_n = state_c;
    case (state_c)
        RESET:  if (load_weights_en) state_n = LOADING;
        LOADING: if (counter == (k*k)) state_n = READY;
        READY: state_n = READY;
        INVALID: state_n = INVALID;
    endcase
end


// Actual convolution stuff here

logic [N-1:0] tmp [k*k+1:0];

// carry in is initialy 0
assign tmp[0] = '0;

// generating the MAC units
generate 
genvar i;
    for (i = 0; i < k * k; i++) begin
    
        // first if loop, we have reached the end of a row
        if ((i+1) % k == 0) begin
            if (i == k*k-1) begin
                (* use_dsp = "yes" *)       // explicitly tell Vivado to use DSP and not mux + adder see: https://docs.amd.com/r/en-US/ug912-vivado-properties/USE_DSP
                mac_unit #(.N(N)) mac(
                    .clk(clk),
                    .reset(global_rst),
                    .ce(ce),
                    .a(data_i),
                    .b(weights_rf[i]),      // each MAC corresponds to ONE weight
                    .c(tmp[i]),
                    .p(conv_o)
                );
            end
            else begin
                logic [N-1:0] temp2;        // input into the shift register since we are on the last elmeent in the row
                (* use_dsp = "yes" *)
                mac_unit #(.N(N)) mac(
                    .clk(clk),
                    .reset(global_rst),
                    .ce(ce),
                    .a(data_i),
                    .b(weights_rf[i]),
                    .c(tmp[i]),
                    .p(temp2)
                );
                
                
                SISO_shift_register#(.DATA_WIDTH(N), .DEPTH(n-k)) SR (
                    .clk(clk),
                    .enable(ce),
                    .reset(global_rst),
                    .data_in(temp2),
                    .data_out(tmp[i+1])
                );
            
            end
        end
        else begin  // not end of row yet!
        (* use_dsp = "yes" *)
        mac_unit #(.N(N)) mac(
                    .clk(clk),
                    .reset(global_rst),
                    .ce(ce),
                    .a(data_i),
                    .b(weights_rf[i]),
                    .c(tmp[i]),
                    .p(tmp[i+1])
                );     
        end    
    end
endgenerate

// actual logic for convolution!
/*

count: Number of clock cycles 
count2: number of valid convolutions per row                
count3: count of number of invalid convolutions per row

*/
logic [31:0] en1, en2, en3;
logic [31:0] count, count2, count3, row_count; 


always @(posedge clk) begin
    if (global_rst) begin
        en1 <= '0;
        en2 <= 1'b1;
        en3 <= '0;
        count <= '0;
        count2 <= '0;
        count3 <= '0;
    end
    else if (ce) begin
        // time it takes for pipeline to fill
        // have k-1 * n since we have row of width n, and we feed in activations serially. So then we feed in (k-1)* n and then on
        // the last row we feed in k-1 since we started from 0
        if (count == (k-1)*n + k -1) begin
            en1 <= 1'b1;
        end
        
        // increment the global counter
        count <= count + 1;
        
        
        // currently counting the wrap around
        // the wrap around is k - 1. Howver since we start from 0 we check k-2
        if (~en2) begin
            if (count3 == k-2) begin
                count3 <= '0;
                en2 <= 1'b1;            // starting a new row now!
            
            end
            else begin
                count3 <= count3 + 1'b1;
            end
        end
               
        if (en1 & en2) begin
            // just finished a row
            if (count2 == n-k) begin
                count2 <= '0;
                en2 <= 1'b0;
                row_count <= row_count + 1;
            end
            else begin
                count2 <= count2 + 1'b1;
            end
        end
        
        // 
        if((((count2 + 1) % s == 0) && (row_count % s == 0))||(count3 == k-2)&&(row_count % s == 0)||(count == (k-1)*n+k-1))
          begin                                                                                                                        
              en3 <= 1;                                                                                                                    
            end
          else 
            en3 <= 0;
        
        
    end
end

assign end_conv = (count>= n*n+2) ? 1'b1 : 1'b0;
assign valid_conv = (en1&&en2&&en3);

endmodule

//module conv2d(
    
//    );
//    //The following logic generates the 'valid_conv' and 'end_conv' output signals that tell us if the output is valid.
////always@(posedge clk) 
////    begin
////      if(global_rst)
////          begin
////            count <=0;                      //master counter: counts the clock cycles
////            count2<=0;                      //counts the valid convolution outputs
////            count3<=0;                      // counts the number of invalid onvolutions where the kernel wraps around the next row of inputs.
////            row_count <= 0;                 //counts the number of rows of the output.  
////            en1<=0;
////            en2<=1;
////            en3<=0;
////          end
////      else if(ce)
////          begin
////            if(count == (k-1)*n+k-1)        // time taken for the pipeline to fill up is (k-1)*n+k-1
////                begin
////                  en1 <= 1'b1;
////                  count <= count+1'b1;
////                end
////            else
////                begin 
////                  count<= count+1'b1;
////                end
////          end
////      if(en1 && en2) 
////          begin
////            if(count2 == n-k)
////                begin
////                  count2 <= 0;
////                  en2 <= 0 ;
////                  row_count <= row_count + 1'b1;
////                end
////            else 
////                begin
////                  count2 <= count2 + 1'b1;
////                end
////          end
    
////      if(~en2) 
////      begin
////          if(count3 == k-2)
////              begin
////                count3<=0;
////                en2 <= 1'b1;
////              end
////          else
////            count3 <= count3 + 1'b1;
////          end
////      //one in every 's' convolutions becomes valid, also some exceptional cases handled for high when count2 = 0
////      if((((count2 + 1) % s == 0) && (row_count % s == 0))||(count3 == k-2)&&(row_count % s == 0)||(count == (k-1)*n+k-1))
////          begin                                                                                                                        
////            en3 <= 1;                                                                                                                             
////          end
////      else 
////        en3 <= 0;
////    end
//endmodule
