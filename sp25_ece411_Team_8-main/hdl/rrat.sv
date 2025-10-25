module rrat(

  input  logic        clk,
  input  logic        rst,
  input  logic        br_mispred,
 
//   input  logic        rnm_en,
//   input  logic  [4:0] rnm_rd_addr,   
//   input  logic  [7:0] prf_tail,

  input  logic        commit,
  input  logic  [4:0] cm_addr,
  input  logic  [6:0] cm_paddr,
  input  logic        arf_ld,
  output logic  [31:0]  rrat_rdy,
  output logic  [6:0] rrat_paddr [31:0]
);

// logic       rrat_rdy[31:0];
// logic [6:0] rrat_paddr[31:0];
//For test

always_ff @(posedge clk)begin

  if(rst)begin
    for(integer i = 0; i < 32; i++)begin
      rrat_paddr[i] <= 7'($unsigned(i));
    end
    rrat_rdy <= 32'd1;
  end
  else if (br_mispred) begin
    for(integer i = 0; i < 32; i++)begin
      rrat_paddr[i] <= 7'($unsigned(i));
    end
  end
  else if (commit && cm_addr != 5'd0) begin
        rrat_paddr[cm_addr] <= cm_paddr;
        rrat_rdy[cm_addr] <= '1;
        if(arf_ld) rrat_paddr[cm_addr] <= {2'b0, cm_addr};
    end
end


endmodule: rrat