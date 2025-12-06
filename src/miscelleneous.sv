// misceelnus moduules


/*

Since argmax takes 8 cycles while mult takes so many more, we can assume that argmax will ALWAYS be ready when vec_in_valid
that is we don't need a vec_in_ready signal, althought we probably should have one just in case. But it will be unused
*/

module argmax #(
    parameter n = 30,    // lnegth of argmax vector
    parameter N = 22    // width of data
)(
    input   logic                   clk, rst, ce,
    input   logic                   vec_in_valid,   // vec in valid signal
    output  logic                   vec_in_ready,
    input   logic signed [N-1:0]    vec_in [n],
    output  logic   [$clog2(n)-1:0]   max, // contains the index of the maximum
    input   logic                   max_out_ready,  // ready to accept max
    output  logic                   max_out_valid   // max out is valid


);
    localparam STAGES = $clog2(n);
    localparam npow2 = 1 << STAGES; // round up to get a power of 2
    logic signed [N-1:0] stage [0:STAGES][0:npow2-1];
    logic [STAGES-1:0] indices [0:STAGES][0:npow2-1];
    //
    /*
    
    READY: Ready to take in input
    CALCUALING: CALCULATING ARGMAX
    VALID: Output is valid
    */
    
    typedef enum logic [2:0] {READY, CALCULATING, VALID} state;
    
    state state_c, state_n;
    
    // counts number of stages we need to iterate through
    logic [$clog2(STAGES)-1:0] CALCULATING_counter;    // counter for calculating state
    
    always_ff @(posedge clk) begin
        if (rst) begin
            state_c <= READY;
        end else if(ce) begin
            state_c <= state_n;
        end
    end
    
    // next state logic
    
    always_comb begin
        state_n = state_c;
        case (state_c)
            READY: begin
                if (vec_in_valid) begin
                    state_n = CALCULATING;
                end
            end
            CALCULATING: begin
                if (CALCULATING_counter == STAGES-1) begin
                    state_n = VALID;
                end
            end
            VALID: begin
                if (max_out_ready) begin
                    state_n = READY;
                end
            end
        endcase
    end
    
    // counter logic
    
    always_ff @(posedge clk) begin
        if (rst) begin
            CALCULATING_counter <= '0;
        end else if (state_c == CALCULATING) begin
            CALCULATING_counter <= CALCULATING_counter + 1;
        end
        else begin
            CALCULATING_counter <= '0;
        end
    end
    
    // output logic
    assign vec_in_ready = (state_c == READY);
    assign max_out_valid = (state_c == VALID);
    
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < npow2; a ++) begin
                stage[0][a] <= '0;   
            end
        end
        else if (state_c == READY && vec_in_valid) begin
            for (int a = 0; a < npow2; a ++) begin
                if (a < n) begin
                    stage[0][a] <= vec_in[a];
                end
                else
                    stage[0][a] <= {1'b1, {(N-1){1'b0}}};  // extend to fill with all 0's
            end
        end
    
    end
    
    always_comb begin
        for (int a = 0; a < npow2; a++) begin
            indices[0][a] = a;
        end
    end
    
    
    
    generate
        genvar s, i;
        for (s = 0; s < STAGES; s++) begin
            // have a plus one, since say n = 8. THen we make 4 comparisons here in this stage
            for (i = 0; i < (npow2 >> (s+1)); i++) begin
                
                always_ff @(posedge clk) begin
                    if (rst) begin
                        stage[s+1][i] <= '0;
                        indices[s+1][i] <= '0;
                    end else if (state_c == CALCULATING) begin
                        stage[s+1][i] <= (stage[s][2*i] > stage[s][2*i+1]) ? stage[s][2*i] : stage[s][2*i+1];
                        indices[s+1][i] <= (stage[s][2*i] > stage[s][2*i+1]) ? indices[s][2*i] : indices[s][2*i+1];
                    end
                
                end
                // not meeting timing with these, changed to clocked
//                assign stage[s+1][i] = (stage[s][2*i] > stage[s][2*i+1]) ? stage[s][2*i] : stage[s][2*i+1];
//                assign indices[s+1][i] = (stage[s][2*i] > stage[s][2*i+1]) ? indices[s][2*i] : indices[s][2*i+1];
            end
        
        end
    endgenerate
    
    assign max = indices[STAGES][0];

endmodule


module argmax_tb;
    localparam n = 10;
    localparam N = 4;
    
    logic   clk = 0;
    always #5 clk = ~clk;
    
    
    logic rst, ce;
    logic   [N-1:0] vec_in [n];
    logic   [$clog2(n)-1:0] max;
    logic                   vec_in_valid;   // vec in valid signal
    logic                   vec_in_ready;
    logic                   max_out_ready;  // ready to accept max
    logic                   max_out_valid;   // max out is valid
    
    
    argmax#(.n(n), .N(N)) DUT(.*);
    
    localparam path = "C:/Users/NODDL/quickDraw/test_vectors/argmax_test/";
    
    localparam tf1 = {path, "argmax_test1.txt"};
    localparam tf2 = {path, "argmax_test2.txt"};
    
    
    task run1 (input string input_file);
        $readmemh(input_file, vec_in);
        while (vec_in_ready != 1'b1)
            @(negedge clk);
        vec_in_valid <= 1;
        @(negedge clk);
        vec_in_valid <= 0;
        while (max_out_valid != 1'b1)
            @(negedge clk);
        max_out_ready <= 1'b1;
        @(negedge clk);
        max_out_ready <= 1'b0;
    endtask
    
    
    
    initial begin
        ce <= 1;
        rst <= 1;
        repeat (3) @(negedge clk);
        rst <= 0;
        run1(tf1);
        //run1(tf2);
        #100;
        $finish;
    
    end

endmodule



module argmax_top_test(
    input   logic Clk,
    input logic reset_rtl_0,
        output logic [7:0] hex_segA,
        output logic [7:0] hex_segB

);
    localparam n = 10;
    localparam N = 4;

    logic   [N-1:0] vec_in [n];
    logic rst, ce;
    logic   [$clog2(n)-1:0] max;
    logic   clk;
    assign clk = Clk;
    assign rst = reset_rtl_0;
    assign hex_segA[3:0] = max;

    assign ce = 1'b1;
    argmax #(.n(n), .N(N)) DUT(.*);
    initial begin
        $readmemh("C:/Users/NODDL/quickDraw/test_vectors/mult_test/argmax_test1.txt", vec_in);
    end
endmodule
