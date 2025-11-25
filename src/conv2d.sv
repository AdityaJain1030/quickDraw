

/*

We plan to stream in the weights

*/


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
    input   logic [(k*k)*N-1:0] kernel_weights,     // TODO: CHANGE TO STREAMING
    
    
    input   logic               load_weights_en,    // enable for loading weights into the convolvler
    input   logic [(k*k)-1:0]   weights_addr,       // address of weights from BRAM or external memory
    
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







endmodule

module conv2d(
    
    );
    //The following logic generates the 'valid_conv' and 'end_conv' output signals that tell us if the output is valid.
//always@(posedge clk) 
//    begin
//      if(global_rst)
//          begin
//            count <=0;                      //master counter: counts the clock cycles
//            count2<=0;                      //counts the valid convolution outputs
//            count3<=0;                      // counts the number of invalid onvolutions where the kernel wraps around the next row of inputs.
//            row_count <= 0;                 //counts the number of rows of the output.  
//            en1<=0;
//            en2<=1;
//            en3<=0;
//          end
//      else if(ce)
//          begin
//            if(count == (k-1)*n+k-1)        // time taken for the pipeline to fill up is (k-1)*n+k-1
//                begin
//                  en1 <= 1'b1;
//                  count <= count+1'b1;
//                end
//            else
//                begin 
//                  count<= count+1'b1;
//                end
//          end
//      if(en1 && en2) 
//          begin
//            if(count2 == n-k)
//                begin
//                  count2 <= 0;
//                  en2 <= 0 ;
//                  row_count <= row_count + 1'b1;
//                end
//            else 
//                begin
//                  count2 <= count2 + 1'b1;
//                end
//          end
    
//      if(~en2) 
//      begin
//          if(count3 == k-2)
//              begin
//                count3<=0;
//                en2 <= 1'b1;
//              end
//          else
//            count3 <= count3 + 1'b1;
//          end
//      //one in every 's' convolutions becomes valid, also some exceptional cases handled for high when count2 = 0
//      if((((count2 + 1) % s == 0) && (row_count % s == 0))||(count3 == k-2)&&(row_count % s == 0)||(count == (k-1)*n+k-1))
//          begin                                                                                                                        
//            en3 <= 1;                                                                                                                             
//          end
//      else 
//        en3 <= 0;
//    end
endmodule
