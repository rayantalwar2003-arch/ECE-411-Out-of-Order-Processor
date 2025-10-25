module rat(

  input  logic        clk,
  input  logic        rst,
 
  input  logic        rnm_en,
  input  logic  [4:0] rnm_rd_addr,   
  input  logic  [7:0] prf_tail,

  input  logic        commit,
  input  logic  [4:0] cm_addr,
  input  logic  [6:0] cm_paddr,

  input  logic  [4:0] cm_rs1_addr, cm_rs2_addr,
  output logic        cm_rs1_rdy, cm_rs2_rdy,
  
  input  logic  [4:0] rs1_addr, rs2_addr,
  output logic  [6:0] rs1_paddr, rs2_paddr,

  output logic         rs1_rdy, rs2_rdy, arf_ld,
  output logic  [31:0] rat_rdy,

  input logic          br_mispred,
  input logic  [31:0]  rrat_rdy 
);

logic [31:0]    ready, compare_result;
logic [6:0] paddr [31:0];

assign arf_ld = commit && paddr[cm_addr] == cm_paddr && rnm_rd_addr != cm_addr;
assign rat_rdy = ready;

always_ff @(posedge clk) begin
    if(rst)begin
        for(integer i = 0; i < 32; i++)begin
            paddr[i] <= 7'($unsigned(i));
        end
        ready <= 32'd1;
    end
    else if (br_mispred) begin
        ready <= rrat_rdy;
        for(integer i = 0; i < 32; i++)begin
            paddr[i] <= 7'($unsigned(i));
        end
    end
    else begin
        if(rnm_en && rnm_rd_addr != '0) begin
            paddr[rnm_rd_addr] <= prf_tail[6:0];
            ready[rnm_rd_addr] <= '0;
        end
        if(commit && paddr[cm_addr] == cm_paddr && rnm_rd_addr != cm_addr) begin
            ready[cm_addr] <= 1'b1;
            paddr[cm_addr] <= {2'b0, cm_addr};
        end
    end
end

always_comb begin
    compare_result = '0;
    rs1_paddr = paddr[rs1_addr];
    rs2_paddr = paddr[rs2_addr];
    rs1_rdy   = ready[rs1_addr];
    rs2_rdy   = ready[rs2_addr];
    cm_rs1_rdy   = ready[cm_rs1_addr];
    cm_rs2_rdy   = ready[cm_rs2_addr];
 end

endmodule : rat