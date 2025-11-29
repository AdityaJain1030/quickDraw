/*

we assume that the INPUT values are unsigned >= 0 numbers! otherwise more complicated logic

assume that input image size is power of 2 otherwise breaks
*/
module pooler #(
    parameter n = 4,        // input image size
    parameter w = 4,        // pooling window size
    parameter N = 4         // data witdth
    
)(
    input   logic           clk, ce, rst, 
    input   logic [N-1:0]   activation_in [n*n],
    output  logic [N-1:0]   activation_out [(n/w)*(n/w)],
    output  logic           pool_ready

);
    // generate a bunch of comparator circuits
    localparam STAGES = $clog2(w*w);    // size of each block
    localparam BLOCK_ROWS = n/w;
    localparam BLOCK_COLS = n/w;
    
    genvar b_r, b_c, s, i;
    generate 
        // generate for each block, where one block is 4x4 and b_r is block row and b_c is block column
        for (b_r = 0; b_r < BLOCK_ROWS; b_r++) begin
            for (b_c = 0; b_c < BLOCK_COLS; b_c++) begin
                // logic/wire generated for each block
                logic [N-1:0] activation_block_in [w*w];
                
                
                always_ff @(posedge clk) begin
                    if (rst) begin
                        for (int a = 0; a < w*w; a++) begin
                             activation_block_in[a] <= '0;
                        end
                    end
                    else if (ce) begin
                        for (int a = 0; a < w*w; a++) begin
                            automatic int row = (w * b_r) + (a / w);
                            automatic int col = (w * b_c) + (a % w);
                            activation_block_in[a] <= activation_in[(row *n) + col];
                        end
                    
                    end
                end
                
                logic [N-1:0] stage [0:STAGES][0:(w*w)-1];
                // assign into stage 0 the comparaotr tree
                always_comb begin
                    for (int i = 0; i < w*w; i++) begin
                        stage[0][i] = activation_block_in[i];
                    end
                end
                
                for (s = 0; s < STAGES; s++) begin
                    // have a plus one, since say n = 8. THen we make 4 comparisons here in this stage
                    for (i = 0; i < (n >> (s+1)); i++) begin
                        assign stage[s+1][i] = (stage[s][2*i] > stage[s][2*i+1]) ? stage[s][2*i] : stage[s][2*i+1];
                    end
                end
                
                
                
                
                
                
                
            // end of singel block/chunk (4x4)
            end
        
        end  
        
        
        
    endgenerate
    
    
    logic [N-1:0] stage [0:STAGES][0:(n*n)-1];  //
//    // will register the first stage, 2D arrays unroll correctly I hope
//    always_ff @(posedge clk) begin
//        if (rst) begin
//            for (int i = 0; i < n; i++
//        end
//    end
//    generate
//        genvar i;
//        for (i = 0; i < n; i++) begin
            
//        end
    
//    endgenerate
        
    // binary tree, same number of comparators, smaller depth
    generate
        for (s = 0; s < STAGES; s++) begin
            // have a plus one, since say n = 8. THen we make 4 comparisons here in this stage
            for (i = 0; i < (N >> (s+1)); i++) begin
                assign stage[s+1][i] = (stage[s][2*i] > stage[s][2*i+1]) ? stage[s][2*i] : stage[s][2*i+1];
            end
        
        end
    endgenerate

endmodule

module comparison_DUT #(
    parameter n = 4,
    parameter N = 4)
(
    output  logic [N-1:0] max
);
    
    
    localparam STAGES = $clog2(n*n);
    logic [N-1:0] stage [0:STAGES][0:(n*n)-1];
    generate
        genvar s, i;
        for (s = 0; s < STAGES; s++) begin
            // have a plus one, since say n = 8. THen we make 4 comparisons here in this stage
            for (i = 0; i < ((n*n) >> (s+1)); i++) begin
                assign stage[s+1][i] = (stage[s][2*i] > stage[s][2*i+1]) ? stage[s][2*i] : stage[s][2*i+1];
            end
        
        end
    endgenerate
    
    assign max = stage[STAGES][0];
    
    
    initial begin
        $readmemh("C:/Users/NODDL/quickDraw/test_vectors/pool_test/compare1.txt", stage[0]);
    end


endmodule


module comparison_tb;
    localparam n = 4;
    localparam N = 4;
    
    logic [N-1:0] max;
    
    comparison_DUT #(.n(n), .N(N)) DUT (.*);
    
    initial begin
        #20;
    end


endmodule
