module gshare_predictor
(
//cpu
 input logic  clk,
 input logic  rst,

 //fetch
 input  logic  [5:0]  pc_next_bits,      //last 4 bits of pc instruction 

 //commit
 input logic          br_wen,              //this signal indicates we have to update the PHT entry as well as the GHR shift reg
 input logic          br_result,       //what to update the last b of ghr with, should come from commit
 input logic   [5:0]  br_pht_index,         //get from commit alongside branch result
 input logic   [1:0]  br_ctr_in,

 output logic         br_pred,          //Prediction: high for taken, low for not taken
 output logic  [5:0]  pht_index_out,
 output logic  [1:0]  pht_ctr_out
);
//for index calculation
logic  [5:0]   ghr_reg;

//check array validity
logic  [63:0]  valid_array;

//pht
logic  [5:0] pht_addr;
logic  [5:0] pht_index;

logic        pht_web, web_reg;   
logic [1:0]  pht_dout; 
logic [1:0]  pht_in; 
   
logic        not_valid;
logic [1:0]  pred_ctr;
logic        conflict;
logic [1:0]  old_val;   //value of entry ctr before writing new one in

assign pht_index = ghr_reg ^ pc_next_bits;
assign not_valid = !valid_array[pht_index_out];

always_comb begin

   pht_addr   = pht_index;
   pht_web    = 1'b1;
   pht_in     = '0;
   pred_ctr   = 2'b10;   //default weakly taken

   if(!not_valid && !br_wen)begin
        pht_addr = pht_index;
        pht_web  = 1'b1; 
        pred_ctr = pht_dout;
//       if (pht_dout[1] != 1'b0 && pht_dout[1] != 1'b1 ||
//     pht_dout[0] != 1'b0 && pht_dout[0] != 1'b1) begin
//     pred_ctr = 2'b10;  // default
//      end  else begin
//         pred_ctr = pht_dout;
//    end
        // pht_addr = pht_index;
        // pht_web  = 1'b1; 

        // if(^pht_dout === 1'bx)pred_ctr = 2'b10;
        // else pred_ctr = pht_dout;
    end

    else if (not_valid && !br_wen)begin
         pred_ctr = 2'b10;
        // pht_web  = 1'b1;
     end

     else if((!not_valid && br_wen && (br_pht_index != pht_index)) || (not_valid && br_wen) )begin
 
        pred_ctr = 2'b10;
        old_val = (!valid_array[br_pht_index]) ? 2'b10 : br_ctr_in;
        pht_addr = br_pht_index;
        pht_web = 1'b0;

        case(br_result)
         1'b1 : pht_in = (old_val == 2'b11)  ? 2'b11 : old_val + 2'b01;    //if brnach was taken
         1'b0 : pht_in = (old_val == 2'b00) ? 2'b00 : old_val - 2'b01;  //if branch was not taken
         endcase
      end

      else if (!not_valid && br_wen && (br_pht_index == pht_index))begin

        old_val = (!valid_array[br_pht_index]) ? 2'b10 : br_ctr_in;
        pht_addr = br_pht_index;
        pht_web = 1'b0;

        case(br_result)
         1'b1 : pht_in = (old_val == 2'b11) ?   2'b11 : old_val + 2'b01;    //if brnach was taken
         1'b0 : pht_in = (old_val == 2'b00) ?   2'b00 : old_val - 2'b01;  //if branch was not taken
         endcase
        pred_ctr = pht_in;
       end
 end

always_ff @(posedge clk) begin
   if(rst)begin
      ghr_reg         <= '0;
      valid_array     <= '0;
      pht_index_out   <= '0;
      web_reg         <= '0;
      // not_valid_piped <= '0;
      // br_pred       <= '0;  
      // pht_ctr_out   <= '0;
   end

   else begin
      if (br_wen)   begin
         ghr_reg  <= {ghr_reg[4:0], br_result};
         valid_array[br_pht_index] <= 1'b1;
      end
      //should always happen
      pht_index_out   <= pht_index;
      // not_valid_piped <= not_valid;
      //  br_pred       <= pred_ctr[1];
      //  pht_ctr_out   <= pred_ctr;
      web_reg         <= pht_web;
   end
end


// logic pht_dout_valid;
// assign pht_dout_valid = (^pht_dout == 1'b0 || ^pht_dout == 1'b1);

// assign br_pred     = pht_dout_valid ? pht_dout[1] : 1'b1;
// assign pht_ctr_out = pht_dout_valid ? pht_dout    : 2'b10;

// assign br_pred     = (^pht_dout === 1'bx) ? 1'b1  : pht_dout[1];
// assign pht_ctr_out = (^pht_dout === 1'bx) ? 2'b10 : pht_dout;

assign br_pred     = (not_valid)  ? 1'b1  : (web_reg ? pht_dout[1] : 1'b1);
assign pht_ctr_out = (not_valid)  ? 2'b10 : (web_reg ? pht_dout : 2'b10);

//signal connections
pht pht_array(
    .clk0(clk),
    .csb0(1'b0),
    .web0(pht_web),
    .addr0(pht_addr),
    .din0(pht_in),
    .dout0(pht_dout)
);

endmodule: gshare_predictor
