/*

we assume that the INPUT values are unsigned >= 0 numbers! otherwise more complicated logic

assume that input image size is power of 2 otherwise breaks
takes one cycle to generate outptu, so output available in the NEXT cycle. i.e. delay of 1

so input, risinge edge clk, rising edge clk and output is ready on that second rsiing edge

input takes one cycle, calcualting takes onecycle. 


we use simple ready and accepted to know when we can calculate and etc
so we will only load in teh input activation if in is ready
we will only be ready to load again/invlaidate activation_ouutu_ready if the activation_out is accepted


REQUIREMNTS WE MUST FOLLOW:

poolder ready && activation_in_ready == 1 then we can start computing, otherwise CANNOT

if actviation_out_accepted && activation_out_ready then WE GO BACK TO LOADING/IDL

*/
module pooler #(
    parameter n = 4,        // input image size
    parameter w = 4,        // pooling window size
    parameter N = 4         // data witdth
    
)(
    input   logic           clk, ce, rst, 
    input   logic           activation_in_ready,
    input   logic           activation_out_accepted,
    input   logic [N-1:0]   activation_in [n*n],
    output  logic [N-1:0]   activation_out [(n/w)*(n/w)],
    output  logic           activation_out_ready,
    output  logic           pooler_ready

);

    typedef enum logic [1:0] {IDLE, CALCULATING, READY} state;
    
    state state_c, state_n;
    
    always_ff @(posedge clk) begin
        if (rst) begin
            state_c <= IDLE;
        end
        else if (ce) begin
            state_c <= state_n;
        end
    end
    
    always_comb begin
        state_n = state_c;
        case (state_c)
            IDLE: begin
                if (activation_in_ready == 1'b1) begin
                    state_n = CALCULATING;
                end
            end
            CALCULATING: begin
                state_n = READY;
            end
            READY: if (activation_out_accepted == 1'b1) begin
                state_n = IDLE;
            end
        endcase
    end
    
    assign activation_out_ready = (state_c == READY);
    assign pooler_ready = (state_c == IDLE);
    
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
                    else if (state_c == IDLE) begin    // only in idle state do we allow this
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
                    for (int a = 0; a < w*w; a++) begin
                        stage[0][a] = activation_block_in[a];
                    end
                end
                
                for (s = 0; s < STAGES; s++) begin
                    // have a plus one, since say n = 8. THen we make 4 comparisons here in this stage
                    for (i = 0; i < ((w*w) >> (s+1)); i++) begin
                        assign stage[s+1][i] = (stage[s][2*i] > stage[s][2*i+1]) ? stage[s][2*i] : stage[s][2*i+1];
                    end
                end
                
                always_ff @(posedge clk) begin
                    if (rst) begin
                            activation_out[(b_r * BLOCK_COLS) + b_c] <= '0;
                    end
                    else if (state_c == CALCULATING) begin   // only asign activation_out if we are currently in calculating state
                        activation_out[(b_r * BLOCK_COLS) + b_c] <= stage[STAGES][0];
                    end
                end
            // end of singel block/chunk (4x4)
            end
        
        end  
        
        
        
    endgenerate
    
    
//    logic [N-1:0] stage [0:STAGES][0:(n*n)-1];  //
        
//    // binary tree, same number of comparators, smaller depth
//    generate
//        for (s = 0; s < STAGES; s++) begin
//            // have a plus one, since say n = 8. THen we make 4 comparisons here in this stage
//            for (i = 0; i < (N >> (s+1)); i++) begin
//                assign stage[s+1][i] = (stage[s][2*i] > stage[s][2*i+1]) ? stage[s][2*i] : stage[s][2*i+1];
//            end
        
//        end
//    endgenerate

endmodule


//module argmax #(
//    parameter n = 30,    // lnegth of argmax vector
//    parameter N = 48
//)(
//    input   logic   clk, rst, ce,
//    input   logic   [N-1:0] vec_in [n],
//    output  logic   [N-1:0] max


//);
//    localparam STAGES = $clog2(n);
//    localparam npow2 = 1 << STAGES; // round up to get a power of 2
//    logic [N-1:0] stage [0:STAGES][0:npow2-1];
    
//    //
    
//    always_ff @(posedge clk) begin
//        if (rst) begin
//            for (int a = 0; a < npow2; a ++) begin
//                stage[a][0] <= '0;   
//            end
//        end
//        else if (ce) begin
//            for (int a = 0; a < npow2; a ++) begin
//                if (a < n) begin
//                    stage[0][a] <= (vec_in[a][N-1] == 1'b1 ? '0 : vec_in[a]);
//                end
//                else
//                    stage[0][a] <= '0;  // extend to fill with all 0's
//            end
//        end
    
//    end
    
    
    
//    generate
//        genvar s, i;
//        for (s = 0; s < STAGES; s++) begin
//            // have a plus one, since say n = 8. THen we make 4 comparisons here in this stage
//            for (i = 0; i < (npow2 >> (s+1)); i++) begin
//                assign stage[s+1][i] = (stage[s][2*i] > stage[s][2*i+1]) ? stage[s][2*i] : stage[s][2*i+1];
//            end
        
//        end
//    endgenerate
    
//    assign max = stage[STAGES][0];

//endmodule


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


module pooler_tb;
    localparam n = 4;
    localparam w = 2;
    localparam N = 4;
    
    logic           clk = 0;
    logic           ce, rst; 
    logic           activation_in_ready;
    logic           activation_out_accepted;
    logic [N-1:0]   activation_in [n*n];
    logic [N-1:0]   activation_out [(n/w)*(n/w)];
    logic           activation_out_ready;
    logic           pooler_ready;
    
    
    always #5 clk = ~clk;
    
    
    pooler #(.n(n), .N(N), .w(w)) DUT(.*);
    
    
    
    logic [N-1:0]   activation_in_test [n*n];       
    //logic [N-1:0]   activation_in2 [n*n];
    string full_path;
    task set_activation(input string test_file);
        activation_in_ready <= 1;
        full_path = {"C:/Users/NODDL/quickDraw/test_vectors/pool_test/", test_file, ".txt"};
        $readmemh(full_path, activation_in_test);
        for (int i = 0; i < n*n; i++) begin
            activation_in[i] = activation_in_test[i];
        end
        while (pooler_ready != 1'b1)
            @(posedge clk);
        @(posedge clk);
        activation_in_ready <= 0;
    endtask
    
    
    initial begin
        rst <= 1;
        ce <= 1;
        activation_out_accepted <= 0;
        repeat (3) @(posedge clk);
        rst <= 0;
        set_activation("activation_in1");
        while (activation_out_ready != 1'b1)
            @(posedge clk);
        $display("Time: %0t", $time);
        repeat (4) @(posedge clk);
        activation_out_accepted <= 1'b1;
        set_activation("activation_in2");
        while( activation_out_ready != 1'b1)
            @(posedge clk);
        $finish;
    end

endmodule




module test_top_pooler
(
    input logic Clk, 
    input logic reset_rtl_0,
    output logic [7:0] hex_segA,
    output logic [7:0] hex_segB
);
    localparam n = 4;
    localparam N = 4;
    localparam w = 2;
    
    logic           clk, ce, rst;
    logic           activation_in_ready;
    logic           activation_out_accepted;
    assign clk = Clk;
    assign ce = 1'b1;
    assign rst = reset_rtl_0; 
    assign activation_in_ready = 1'b1;
    assign activation_out_accepted = 1'b1;
    
    logic [N-1:0]   activation_in [n*n];
    
    logic [N-1:0]   activation_out [(n/w)*(n/w)];
    logic           activation_out_ready;
    logic           pooler_ready;
    
    pooler #(.n(n), .N(N), .w(w)) DUT(.*);
    
    //assign hex_segA[3:0] = activation_out[0];
    
    assign hex_segA[3:0] = activation_out[0];
    assign hex_segA[7:4] = activation_out[1];
    assign hex_segB[3:0] = activation_out[2];
    assign hex_segB[7:4] = activation_out[3];
    
    initial begin
        $readmemh("C:/Users/NODDL/quickDraw/test_vectors/pool_test/activation_in1.txt", activation_in);
    
    end

endmodule




