
/*

Multiplciation unit, takes in one filter/flattened filter which is a row vector, call it v and multiplies
with weight matrix W. so vW = y

We will keep BRAM inside the mult_unit and it will stream on its own

mult_unit will also most likely contain the argmax as well/we will output the argmax as well


ready := reciever of data is ready to accept data
valid := sender of data asserts when data sent will be valid
*/


module mult_unit#(
    parameter num_classes = 30,
    parameter flat_dim = 64,
    parameter DW = 4,
    parameter num_filters = 32
)(
    input   logic               clk, ce, rst,
    
    // input vector handshake signals
    input   logic [DW-1:0]      vec_in [flat_dim],
    input   logic               vec_in_valid,
    output  logic               vec_in_ready, 
    
    // handshake singals for the multiplication happening in between we will do 32 filter multiplcaitons
    output  logic               filter_mult_complete,
    
    
    // output prediction handshake signals (technically it will always be ready for an output anyways?
    input   logic               out_ready,
    output  logic               out_valid,     
    
    
    output  logic [$clog2(num_classes)-1:0] predicted_class


);
    // state control logic
    // IDLE, ready to either load weights or multiply
    // LOADING: loading weights and vector in
    // MULTIPLYING: perofrming  multiplcaiton
    // Valid: Output is valid
    
    // need counters for the state LOADING, MULTIPLYING
    typedef enum logic [2:0] {IDLE, LOADING, MULTIPLYING, MULT_COMPLETE, OUT_VALID} state;
    state state_c, state_n;
    
    // coudl reuse counter but we separate fro the sake of debugging + clarity
    logic [$clog2(flat_dim*num_classes)-1:0] loading_counter;
    logic [$clog2(flat_dim+1)-1:0] mult_counter;
    
    logic [$clog2(num_filters)-1:0] filter_count;   // count of current number of filters processed
    
    always_ff @(posedge clk) begin
        if (rst)
            state_c <= IDLE;
        else
            state_c <= state_n;
    end
    
    always_comb begin
        state_n = state_c;
        case (state_c)
            IDLE: begin
                // we will be loading weights if the vector in is valid. And we also load the vecotr in as well
                // 
                if (vec_in_valid) begin
                    state_n = LOADING;
                end
            end
            LOADING: begin
                if (loading_counter == (flat_dim*num_classes - 1))
                    state_n = MULTIPLYING;
            end
            MULTIPLYING: begin
                if (mult_counter == (flat_dim-1))
                    state_n = MULT_COMPLETE;
            end
            MULT_COMPLETE: begin
                if (mult_counter == flat_dim - 1)
                    state_n = OUT_VALID;
                else begin
                    state_n = IDLE;
                end
            end
            OUT_VALID: begin
                if (out_ready) begin
                    state_n = IDLE;
                end
            end
        endcase
    end
    
    // counter logic for loading
    always_ff @(posedge clk) begin
        if (rst) begin
            loading_counter <= '0;
        end
        else if (state_c == LOADING)
            loading_counter <= loading_counter + 1; 
        else 
            loading_counter <= '0;
    end
    
    // counter logic for multiplying
    always_ff @(posedge clk) begin
        if (rst) begin
            mult_counter <= '0;
        end
        else if (state_c == MULTIPLYING)
            mult_counter <= mult_counter + 1; 
        else 
            mult_counter <= '0;
    end
    
    always_ff @(posedge clk) begin
        if (rst) begin
            filter_count <= '0;
        end
        else if ((mult_counter == flat_dim - 1) && (state_c == MULTIPLYING))    // multiplying but last multiplciaton
            filter_count <= filter_count + 1;
        else if (state_c == OUT_VALID)
            filter_count <= '0;
    end
    
    
    
    
    logic [47:0] temp_accumulator [num_classes];
    
    logic [DW-1:0]  vec_flattened [flat_dim];
    
    
      /*
        If in IDLE and valid, and vec_in_valid we will load the vec_flattened!
    
    
    */
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < flat_dim; a++) begin
                vec_flattened[a] <= '0;
            end
        end
        else if((state_c == IDLE) && vec_in_valid) begin
            for (int a = 0; a < flat_dim; a++) begin
                vec_flattened[a] <= vec_in[a];
            end
        end
    end
    
    // BRAM memory block
    logic [DW-1:0] mem_weight;
    
    
    test_mem_gen test_mem(
                        .clka(~clk),
                        .addra(loading_counter),
                        .douta(mem_weight),
                        .ena(1'b1)
    );
    
    logic [DW-1:0] weight_regs [flat_dim * num_classes]; // ~1920 4 bit weights
    
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < flat_dim * num_classes; a++) begin
                weight_regs[a] <= '0;
            end
        end
        else if (state_c == LOADING) begin
            weight_regs[loading_counter] <= mem_weight;
        end
    end
    
    
    genvar i;
    generate
        for (i = 0; i < num_classes; i++) begin
            (* use_dsp = "yes" *)
            mac_unit#(.weight_W(4), .DW(25)) PE_inst (
                .clk(clk),
                .rst(rst),
                
            );
            
            
            
            
        end
        
    
    endgenerate
    
    
    
endmodule




module mult_unit_tb;
    localparam num_classes = 1;
    localparam flat_dim = 10;
    localparam DW = 4;
    localparam num_filters = 32;
    logic               clk = 0;
    always #5 clk = ~clk;
    logic  ce, rst;
    
    // input vector handshake signals
    logic [DW-1:0]      vec_in [flat_dim];
    logic               vec_in_valid;
    logic               vec_in_ready; 
    
    // handshake singals for the multiplication happening in between we will do 32 filter multiplcaitons
    logic               filter_mult_complete;
    
    
    // output prediction handshake signals (technically it will always be ready for an output anyways?
    logic               out_ready;
    logic               out_valid;    
    
    
    logic [$clog2(num_classes)-1:0] predicted_class;
    
    mult_unit#(num_classes, flat_dim, DW, num_filters) DUT (.*);
    
    
    
    
    initial begin
        rst <= 1;
        repeat (3) @(negedge clk);
        rst <= 0;
        vec_in_valid <= 1'b1;
        repeat (30) @(negedge clk);
        $finish;
    end
    
    
    
    
    
    initial begin
        
    end
    
endmodule


























/*

Systolic Array implemtation, modified google TPU matrix multiplication

Weight stationary, so we stream in the inputs

inputs move from top to botttom, partial sums move from left to right


we will be doing W^T x^T where x is oriignally a row vector so we get a column vector out

r = number of classes; number of rows in weight matrix; will be the number of classes
c = how many rows in the x^T vector (only one column); number of columns in weight matrix; will be 64 since that is 8x8 output of pool

*/

// actual systolic array

// NVM CANNOT DO SYSTOLIC ARRAY!!!!! NOT ENOUGH DSPS (only 120) but need as as many as the systolic array size!

module sys_array #(
    parameter r = 30,
    parameter c = 64,
    parameter weight_W = 4,   // input data width andn weight width
    parameter AW       = 32   // accumlator width we would like each PE to have and ultimatley outptu data width, AW = DW
)(
        input   logic               clk, rst, ce,
        input   logic               load_weight_en,
        input   logic  [weight_W-1:0]     weight_in,     
        input   logic               out_vector_accepted,        
        output  logic  [AW-1:0]     out_vector [r]
    );
    
    logic [AW-1:0] temp_vector [r];
    always_comb begin
        for (int i = 0; i < r; i++) begin
            out_vector[i] = temp_vector[i];
        end
    end
    
    // IDLE is when it can either start loading_weights or start multiplying. When we are in ouptut ready we define/reuqire go back to 
    // IDLE once the output has been asserted/taken
    typedef enum logic [3:0] {IDLE, LOADING_WEIGHTS, MULTIPLYING, OUTPUT_READY} state;
    
    
    state state_c, state_n;
    
    // loading weights counter and multiplying counter
    localparam LW_CYCLES = r*c;   // number of loading cycles
    localparam MULT_CYCLES = r + c; // number of multiplication cycles
    
    logic [$clog2(LW_CYCLES)-1:0] load_weight_counter;
    logic [$clog2(MULT_CYCLES)-1:0] mult_counter;
    
    always_ff @(posedge clk) begin
        if (rst)
            state_c <= IDLE;
        else
            state_c <= state_n;
    end
    
    // counter logic
    always_ff @(posedge clk) begin
        if (rst)
            load_weight_counter <= '0;
        else if (state_c == LOADING_WEIGHTS)
            load_weight_counter <= load_weight_counter + 1;
        else
            load_weight_counter <= '0;  
    end
    
    always_ff @(posedge clk) begin
        if (rst)
            mult_counter <= '0;
        else if (state_c == MULTIPLYING)
            mult_counter <= mult_counter + 1;
        else
            mult_counter <= '0;
    end
    
    
    // next state logic
    always_comb begin
        state_n = state_c;
        
        case (state_c)
            IDLE: begin
                if (load_weight_en) begin
                    state_n = LOADING_WEIGHTS;
                end
            end
            LOADING_WEIGHTS: begin
                if (load_weight_counter == LW_CYCLES)
                    state_n = IDLE;
            end
            MULTIPLYING: begin
                if (mult_counter == MULT_CYCLES) begin
                    state_n = OUTPUT_READY;
                end
            end
            OUTPUT_READY: begin
                if (out_vector_accepted == 1'b1) begin
                    state_n = IDLE;
                end
            end
        endcase
    
    end
    
    
    // acutal PE units (mac + other stuff) in the sys_array
    // cannot wire up in parallel... hence when we load the weights, we will basically be loading sequnetially
    //logic load_weight_en_PE [r*c+1];    // extra signal we propagate but won't reallyt use hecne +1
    logic load_weight_en_PE;
    assign load_weight_en_PE = (state_c == LOADING_WEIGHTS);
    
    
    logic [weight_W-1:0] weight_in_PE [r*c+1];
    assign weight_in_PE[r*c] = weight_in;
    
    logic [AW-1:0] inputs;
    //    genvar q, w;
//    generate
//        // generating for EVERY PE unit
//        for (a = r*c-1; a >= 0; a--) begin
//            // streaming the enable and loading
//            always_ff @(posedge clk) begin
//                if (rst) begin
//                    weight_in_PE[a] <= '0;
//                end
//                else begin
//                    weight_in_PE[a] <= weight_in_PE[a+1];
//                end
//            end
            
            
            
//            PE_unit #(.weight_W(weight_W), .DW(AW)) PE(
//                .clk(clk),
//                .rst(rst),
//                .load_weight_en(load_weight_en_PE),
//                .weight_in(weight_in_PE[a]),
//                .
            
//            );
        
        
        
        
        
        
        
        
//        end
    
//    endgenerate
    
    
    
    
endmodule


/*

computes c_out = a * w + c_in

where c_out is the parital sum to propagate, and a is the input and c_in is the previous partial sum and w is the weight
*/

module PE_unit #(
    parameter weight_W = 4, // weight width
    parameter DW = 25       // data width
)(
    input   logic                   clk, rst, ce,
    input   logic                   load_weight_en,
    input   logic       [weight_W-1:0]    weight_in,
    input   logic signed      [DW-1:0]    a_in, c_in,
    output  logic       [DW-1:0]    a_out, c_out
);
    logic signed [weight_W-1:0] w;
    assign w = weight_in;
    
    
    // we do REG-> MULT-> REG->ADD, MULT does not use c_in or c_out!
    logic [DW-1:0] c_q, prod_q;      // put the adder AFTER the flip flop, still within one clock cycle, hopefully timing DOES NOT BREAK
    
    
    always @(posedge clk) begin
        if (rst) begin
            a_out <= '0;
            prod_q <= '0;
            c_q <= '0;
        end
        else begin
            a_out <= a_in;
            c_q <= c_in;
            (* use_dsp = "yes" *)
            prod_q <= (a_in*w);        // using a DSP here      
        end
    end
    
    assign c_out = prod_q + c_q;

    
    
    // inital begin for testing
    
//    initial begin
//        $readmemh 
//    end
    
endmodule



module PE_unit_tb;
    localparam weight_W = 4;
    localparam DW = 32;
    logic                   clk = 0;
    logic  rst, ce;
    logic                   load_weight_en;
    logic       [weight_W-1:0]    weight_in;
    logic       [DW-1:0]    a_in, c_in;
    logic       [DW-1:0]    a_out, c_out;
    
    always #5 clk = ~clk;
    
    PE_unit #(.weight_W(weight_W), .DW(DW)) DUT (.*);
    
    initial begin
        rst <= 1;
        ce  <= 1;
        repeat (3) @(negedge clk);
        rst <= 0;
        weight_in <= 4'hF;
        load_weight_en <= 1;
        @(negedge clk);
        load_weight_en <= 0;
        a_in <= 32'h5;
        c_in <= 32'h0;
        @(negedge clk);
        $finish;
    
    end
    
    
    
    

endmodule

