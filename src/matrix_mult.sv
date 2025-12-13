module mult_unit_top(
    input logic Clk,
    input logic reset_rtl_0,
    output logic [7:0] hex_segA,
    output logic [7:0] hex_segB

);
    localparam num_classes = 30;
    localparam flat_dim = 64;
    localparam num_filters = 32;
    localparam DW = 4;
    
    
    localparam test_folder_name = "mult_test2_32F_64_30/";
    localparam MEMFILE = {"C:/Users/NODDL/quickDraw/test_vectors/mult_test/", test_folder_name, "weights.txt"};

    logic               clk, ce, rst;
    
    assign clk = Clk;
    // input vector handshake signals
    logic [DW-1:0]      vec_in [flat_dim];
     logic               vec_in_valid;
    logic               vec_in_ready; 
    
    // handshake singals for the multiplication happening in between we will do 32 filter multiplcaitons
    logic               filter_mult_complete;
    
    
    // output prediction handshake signals (technically it will always be ready for an output anyways?
    logic               out_ready;
    logic               out_valid;     
    logic [$clog2(num_classes):0] predicted_class;

    assign rst = reset_rtl_0;
    
    assign hex_segA = predicted_class[2:0];

    (* keep = "true" *) 
    (* dont_touch = "true" *)
    mult_unit #(num_classes, flat_dim, DW, num_filters, MEMFILE) DUT(.*);



endmodule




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
    parameter num_filters = 32,
    parameter MEMFILE = ""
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
    // MULT_COMPLETE: multilcation is complete
    // OUT_Valid: Output is valid (prediction)
    //  CLEANUP: Finished after otptu isv alid, perofrm any necessary cleanup to prepare fro next prediction
    // need counters for the state LOADING, MULTIPLYING
    typedef enum logic [3:0] {IDLE, LOADING, MULTIPLYING, MULT_COMPLETE, LOAD_BIAS, ADD_BIAS, ARG_MAX, OUT_VALID, CLEANUP} state;
    state state_c, state_n;
    
    // coudl reuse counter but we separate fro the sake of debugging + clarity, these are STATE counters
    logic [$clog2(num_classes):0] loading_counter;
    logic [$clog2(flat_dim):0] mult_counter;
    
    logic [$clog2(num_filters):0] filter_count;   // count of current number of filters processed
    
    
    logic [$clog2(num_classes):0] bias_counter;
    
    // we DO NOT have a counter for ARGMAX! since it is a separate module (not internal so we use handshake signals)
    
    // argmax handshake
    
    logic                   argmax_vec_in_valid;   // vec in valid signal
    logic                   argmax_vec_in_ready;
    logic                   argmax_max_out_ready;  // ready to accept max
    logic                   argmax_max_out_valid;   // max out is valid
    
    // handhsake signals depend on state
    assign argmax_vec_in_valid = (state_c == ARG_MAX);
    assign argmax_max_out_ready = {state_c == ARG_MAX}; // ready immedalty when in ARG_MAX stage
    
    // iteration counter
    //logic [$clog2(flat_dim)-1:0] mult_iter;     // counters number of iterations
    
    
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
                if (loading_counter == (num_classes-1))
                    state_n = MULTIPLYING;
            end
            MULTIPLYING: begin  // multiplying literally takes ONE CYCLE
                // if mult_counter is not flat_dim-1 then we go back to LOADING!
                if (mult_counter == (flat_dim-1))
                    state_n = MULT_COMPLETE;  
                else begin
                    state_n = LOADING;
                end  
            end
            MULT_COMPLETE: begin
                if (filter_count == num_filters)
                    state_n = LOAD_BIAS;
                else begin
                    state_n = IDLE;
                end
            end
            LOAD_BIAS: begin
                if (bias_counter == (num_classes - 1))
                    state_n = ADD_BIAS;
            end
            ADD_BIAS: state_n = ARG_MAX;
            ARG_MAX: begin
                if (argmax_max_out_valid) begin
                    state_n = OUT_VALID;
                end
            end
            OUT_VALID: begin
                if (out_ready) begin
                    state_n = CLEANUP;
                end
            end
            CLEANUP: state_n = IDLE;
        endcase
    end
    
    // counter logic for loading
    always_ff @(posedge clk) begin
        if (rst) begin
            loading_counter <= '0;
        end
        else if (state_c == LOADING)
            loading_counter <= loading_counter + 1; 
        else // reset the loading counter
            loading_counter <= '0;
    end
    
    // counter logic for multiplying
    always_ff @(posedge clk) begin
        if (rst) begin
            mult_counter <= '0;
        end
        else if (state_c == MULTIPLYING)
            mult_counter <= mult_counter + 1; // mult counter is PRESERVED between states between swithcing between laoding and MULTIPLYING
        else if (state_c == MULT_COMPLETE) begin    // could tehcnically do this in cleanup stage but will reset it immedailty after its no longer needed
            mult_counter <= '0;
        end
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
    
    always_ff @(posedge clk) begin
        if (rst) begin
            bias_counter <= '0;
        end
        else if (state_c == LOAD_BIAS) begin
            bias_counter <= bias_counter + 1;
        end
        else
            bias_counter <= '0;
    
    end
    
    
  
    
    // output logic dependnet on state
    always_comb begin
        vec_in_ready = (state_c == IDLE);
        filter_mult_complete = (state_c == MULT_COMPLETE);
        out_valid = (state_c == OUT_VALID);
    end
    
    
    
    
    
    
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
    
    
    // logic for calculaitng address in BRAM block
    /*
   In BRAM: Weights for Multiplication
   
   0x000     +----------+
   row 0 ===>|          |===> filter 1
             |          |
             |          |===> filter 2
   6x5FF     +----------+
*/
    
    
    logic [$clog2(flat_dim*num_classes*num_filters + num_classes)-1:0]    curr_address;   // each address is one kernel weight
    
    
    // essnetially want the memory address "one step ahead" 
    /*
    
        two designs, either increment based upon state next
        or create a next_address counter and have it be curr_address + 1
    */                                                                       // we need to change each time
    always_ff @(posedge clk) begin
        if (rst)
            curr_address <= '0;
        else if ((state_n == LOADING) || (state_n == LOAD_BIAS))    // check if next state is loading
            curr_address <= curr_address + 1;
        else if (state_c == CLEANUP)
            curr_address <= '0;
    end
    
    
    
    // BRAM memory block
    logic [DW-1:0] mem_weight;
    
    
    
    /*
        We always either come from IDLE OR MUULTIPLYING! So that means we can switch to the NEXT
        ADDRESS during the transitition! THat way we are "one step" ahead but reading one step behind!
    
    
    */
    // switch between MNIST AND IMAGES
    localparam MULT_MEMFILE = "C:/Users/NODDL/quickDraw/test_vectors/original_weights/MNIST_WEIGHTS/w_fc.coe";
    
    custom_bram #(.ADDR_W($clog2(flat_dim*num_classes*num_filters + num_classes)), .DATA_W(4), 
                        .MEMFILE(MEMFILE)) linear_weights (
                        .clk(clk),
                        .addr(curr_address),
                        .dout(mem_weight),
                        .en(1'b1)
    );
    
//    BRAM_linear_weight linear_weights (
//            .clka(clk),
//            .addra(curr_address),
//            .ena(1'b1),
//            .douta(mem_weight)
    
//    );
    
    logic signed [DW-1:0] bias_regs [num_classes]; // final bias vector
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < num_classes; a++) begin
                bias_regs[a] <= '0;
            end
        end
        else if (state_c == LOAD_BIAS) begin
            bias_regs[bias_counter] <= mem_weight;
        end
    end
    
    // edit changed from flat_dim * num_classes to flat_dim.. we will be resuing registers basically
    logic signed [DW-1:0] weight_regs [num_classes]; // 
    
    always_ff @(posedge clk) begin
        if (rst) begin
            for (int a = 0; a < num_classes; a++) begin
                weight_regs[a] <= '0;
            end
        end
        else if (state_c == LOADING) begin
            weight_regs[loading_counter] <= mem_weight;
        end
    end
    
    // remap into 2D vector
//    logic signed [DW-1:0] weights_2d [flat_dim][num_classes];
//    always_comb begin
//        for (int a = 0; a < flat_dim; a++) begin
//            for (int b = 0; b < num_classes; b++) begin
//                weights_2d[a][b] = weight_regs[num_classes * a + b];
//            end
        
//        end
//    end
    
    // DATA WIDTH
    localparam data_width = 22;
    logic signed [data_width-1:0] temp_accumulator [num_classes]; // temp[num_classes] 
    logic mac_en;
    assign mac_en = (state_c == MULTIPLYING);
    
    genvar i;
    generate
        for (i = 0; i < num_classes; i++) begin
            
            
            logic signed [data_width-1:0] c_out;
            (* use_dsp = "yes" *)
            mac_custom#(.weight_width(4), .data_width(22)) PE_inst (
                .clk(clk),
                .rst(rst || (state_c == CLEANUP)),
                .ce(mac_en),          // only enabled while multiplying
                .a(vec_flattened[mult_counter]),
                .w(weight_regs[i]),
                .c_in(temp_accumulator[i]),
                .c_out(temp_accumulator[i])     // basically feeds back into same accumatlor since we are sliding down theh weights!
                
                
            );
            
           
            
            
            
            
        end
        
    
    endgenerate
    
    
//    always_ff @(posedge clk) begin
//        if (rst) begin
//            for (int a = 0; a < num_classes; a++) begin
//                temp_accumulator[a] <= '0;
//            end
//        end
//        else if (state_c == CLEANUP) begin
//            for (int a = 0; a < num_classes; a++) begin
//                temp_accumulator[a] <= '0;
//            end
//        end
        
    
//    end
 
    logic signed [data_width-1:0] argmax_vec_in [num_classes];
    always_ff @(posedge clk) begin
        if (rst)  begin
            for (int a = 0; a < num_classes; a++) begin
                argmax_vec_in[a] <= '0;
            end
        end
        else if (state_c == ADD_BIAS) begin
            for (int a = 0; a < num_classes; a++) begin
                argmax_vec_in[a] <= bias_regs[a] + temp_accumulator[a];
            end
        end
    end
    
    
    
    argmax #(.N(data_width), .n(num_classes)) argmax_inst (
            .clk(clk),
            .rst(rst),
            .ce(state_c == ARG_MAX),
            .vec_in(argmax_vec_in),
            .max(predicted_class),
            .vec_in_valid(argmax_vec_in_valid),
            .vec_in_ready(argmax_vec_in_ready),
            .max_out_ready(argmax_max_out_ready),
            .max_out_valid(argmax_max_out_valid)
    );
    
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
                    state_n = MULTIPLYING;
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

