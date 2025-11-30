// misceelnus moduules




module argmax #(
    parameter n = 30,    // lnegth of argmax vector
    parameter N = 22    // width of data
)(
    input   logic                   clk, rst, ce,
    input   logic signed [N-1:0]    vec_in [n],
    output  logic   [$clog2(n)-1:0] max // contains the index of the maximum


);
    localparam STAGES = $clog2(n);
    localparam npow2 = 1 << STAGES; // round up to get a power of 2
    logic signed [N-1:0] stage [0:STAGES][0:npow2-1];
    logic [STAGES-1:0] indices [0:STAGES][0:npow2-1];
    //
    
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < npow2; a ++) begin
                stage[0][a] <= '0;   
            end
        end
        else if (ce) begin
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
                assign stage[s+1][i] = (stage[s][2*i] > stage[s][2*i+1]) ? stage[s][2*i] : stage[s][2*i+1];
                assign indices[s+1][i] = (stage[s][2*i] > stage[s][2*i+1]) ? indices[s][2*i] : indices[s][2*i+1];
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

    argmax#(.n(n), .N(N)) DUT(.*);
    
    initial begin
        $readmemh("C:/Users/NODDL/quickDraw/test_vectors/mult_test/argmax_test1.txt", vec_in);
        ce <= 1;
        rst <= 0;
        #20;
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
