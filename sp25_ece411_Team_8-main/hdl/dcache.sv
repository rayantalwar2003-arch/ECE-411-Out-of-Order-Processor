module dcache 
import types::*;
(
    input   logic           clk,
    input   logic           rst,

    // cpu side signals, ufp -> upward facing port
    input   logic   [31:0]  ufp_addr,
    input   logic   [3:0]   ufp_rmask,
    input   logic   [3:0]   ufp_wmask,
    output  logic   [31:0]  ufp_rdata,
    input   logic   [31:0]  ufp_wdata,
    output  logic           ufp_resp,

    // memory side signals, dfp -> downward facing port
    output  logic   [31:0]  dfp_addr,
    output  logic           dfp_read,
    output  logic           dfp_write,
    input   logic   [255:0] dfp_rdata,
    output  logic   [255:0] dfp_wdata,
    input   logic           dfp_resp
);
    parameter SETS        = 16;
    parameter WAYS        = 4;
    parameter LINE_SIZE   = 256;
    parameter OFFSET_BITS = 5;
    parameter SET_BITS    = 4;
    parameter TAG_BITS    = 23;

    state_t state, state_next;

    logic [LINE_SIZE-1:0]   line_buffer, line_buffer_reg;
    logic [31:0]            wbufferword_reg; 
    logic [26:0]            buffer_addr, buffer_addr_reg;

    logic [TAG_BITS-1:0]    addr_tag;
    logic [SET_BITS-1:0]    addr_set;
    logic [OFFSET_BITS-1:0] addr_offset;
    logic [1:0]             hit_way;
    logic [1:0]             lru_decode;
    logic [255:0]           wdata_reg, wdata_reg_next;
    logic [31:0]            waddr_reg, waddr_reg_next;
    logic [255:0]           wcache_reg;
    logic [31:0]            wcacheword_reg; 
    logic [255:0]           rcache_reg[WAYS];
    logic [31:0]            rcache_reg_32[WAYS];
    logic [3:0]             ufp_rmask_reg;
    logic [3:0]             ufp_wmask_reg;
    logic                   hit_val;

    logic                csb0_data   [WAYS];
    logic                web0_data   [WAYS];
    logic [31:0]         wmask0_data [WAYS];
    logic [SET_BITS-1:0] addr0_data  [WAYS];
    logic [255:0]        din0_data   [WAYS];
    logic [255:0]        dout0_data  [WAYS];

    logic                csb0_tag    [WAYS];
    logic                web0_tag    [WAYS];
    logic [SET_BITS-1:0] addr0_tag   [WAYS];
    logic [TAG_BITS-1:0] din0_tag    [WAYS];
    logic [TAG_BITS-1:0] dout0_tag   [WAYS];

    logic                csb0_valid  [WAYS];
    logic                web0_valid  [WAYS];
    logic [SET_BITS-1:0] addr0_valid [WAYS];
    logic                din0_valid  [WAYS];
    logic                dout0_valid [WAYS];

    logic                csb0_dirty  [WAYS];
    logic                web0_dirty  [WAYS];
    logic [SET_BITS-1:0] addr0_dirty [WAYS];
    logic                din0_dirty  [WAYS];
    logic                dout0_dirty [WAYS];

    logic                csb0_lru;
    logic                web0_lru;
    logic [WAYS-1:0]     addr0_lru;
    logic [2:0]          din0_lru;
    logic [2:0]          dout0_lru;

    generate for (genvar i = 0; i < 4; i++) begin : arrays
        mp_cache_data_array data_array (
            .clk0       (clk & !csb0_data[i]),
            .csb0       (csb0_data[i]),
            .web0       (web0_data[i]),
            .wmask0     (wmask0_data[i]),
            .addr0      (addr0_data[i]),
            .din0       (din0_data[i]),
            .dout0      (dout0_data[i])
        );
        mp_cache_tag_array tag_array (
            .clk0       (clk),
            .csb0       (csb0_tag[i]),
            .web0       (web0_tag[i]),
            .addr0      (addr0_tag[i]),
            .din0       (din0_tag[i]),
            .dout0      (dout0_tag[i])
        );
        sp_ff_array valid_array (
            .clk0       (clk),
            .rst0       (rst),
            .csb0       (csb0_valid[i]),
            .web0       (web0_valid[i]),
            .addr0      (addr0_valid[i]),
            .din0       (din0_valid[i]),
            .dout0      (dout0_valid[i])
        );
        sp_ff_array dirty_array (
            .clk0       (clk),
            .rst0       (rst),
            .csb0       (csb0_dirty[i]),
            .web0       (web0_dirty[i]),
            .addr0      (addr0_dirty[i]),
            .din0       (din0_dirty[i]),
            .dout0      (dout0_dirty[i])
        );
    end endgenerate

    sp_ff_array #(
        .WIDTH      (3)
    ) lru_array (
        .clk0       (clk),
        .rst0       (rst),
        .csb0       (csb0_lru),
        .web0       (web0_lru),
        .addr0      (addr0_lru),
        .din0       (din0_lru),
        .dout0      (dout0_lru)
    );

    always_comb begin
        state_next = state;

        dfp_read    = 1'b0;
        dfp_write   = 1'b0;
        dfp_addr    = 'x;
        dfp_wdata   = 'x;
        ufp_rdata   = 'x;

        line_buffer_reg = line_buffer;
        buffer_addr_reg = buffer_addr;
        wbufferword_reg = '0;

        for (integer i=0; i<WAYS; i++) begin
            csb0_data[i]   = 1'b1;
            web0_data[i]   = 1'b1;
            wmask0_data[i] = 'x;
            addr0_data[i]  = 'x;
            din0_data[i]  = 'x;

            csb0_tag[i]    = 1'b1;
            web0_tag[i]    = 1'b1;
            addr0_tag[i]   = 'x;
            din0_tag[i]  = 'x;

            csb0_valid[i]  = 1'b1;
            web0_valid[i]  = 1'b1;
            addr0_valid[i] = 'x;
            din0_valid[i]  = 'x;

            csb0_dirty[i]  = 1'b1;
            web0_dirty[i]  = 1'b1;
            addr0_dirty[i] = 'x;
            din0_dirty[i]  = 'x;

            rcache_reg[i]  = 'x;
            rcache_reg_32[i]  = 'x;
        end

        csb0_lru   = 1'b1;
        web0_lru   = 1'b1;
        addr0_lru  = 'x;
        din0_lru   = 'x;

        ufp_resp   = 1'b0;

        hit_way     = 'x;
        hit_val = '0;
        wdata_reg_next = 'x;
        waddr_reg_next = 'x;

        unique case (dout0_lru)
            3'b011, 3'b111 : lru_decode = 2'b00;
            3'b001, 3'b101 : lru_decode = 2'b01;
            3'b100, 3'b110 : lru_decode = 2'b10;
            3'b000, 3'b010 : lru_decode = 2'b11;
        endcase

        unique case (state)
            S_IDLE: begin
                state_next = S_IDLE;
                if (|ufp_rmask) begin
                    if(ufp_addr[31:5] == buffer_addr) begin
                        state_next = S_IDLE;
                        ufp_rdata  = line_buffer[ufp_addr[4:2]*32 +: 32];
                        ufp_resp   = '1;
                    end else begin
                        state_next = S_TAG_CHECK;

                        csb0_lru  = 1'b0;
                        addr0_lru = ufp_addr[8:5];

                        for (integer i=0; i<WAYS; i++) begin
                            csb0_data[i]  = 1'b0;
                            csb0_tag[i]   = 1'b0;
                            csb0_valid[i] = 1'b0;
                            csb0_dirty[i] = 1'b0;

                            addr0_data[i]  = ufp_addr[8:5];
                            addr0_tag[i]   = ufp_addr[8:5];
                            addr0_valid[i] = ufp_addr[8:5];
                            addr0_dirty[i] = ufp_addr[8:5];
                        end
                    end
                end else if (|ufp_wmask) begin
                    if(ufp_addr[31:5] == buffer_addr) begin
                        state_next = S_IDLE;
                        wbufferword_reg = line_buffer_reg[ufp_addr[4:2]*32 +: 32];
                        for (integer b=0; b<4; b++) begin
                            if(ufp_wmask[b]) wbufferword_reg[8*b +: 8] = ufp_wdata[8*b +: 8];
                        end
                        line_buffer_reg[ufp_addr[4:2]*32 +: 32] = wbufferword_reg;
                    end

                    state_next = S_TAG_CHECK;

                    csb0_lru  = 1'b0;
                    addr0_lru = ufp_addr[8:5];

                    for (integer i=0; i<WAYS; i++) begin
                        csb0_data[i]  = 1'b0;
                        csb0_tag[i]   = 1'b0;
                        csb0_valid[i] = 1'b0;
                        csb0_dirty[i] = 1'b0;

                        addr0_data[i]  = ufp_addr[8:5];
                        addr0_tag[i]   = ufp_addr[8:5];
                        addr0_valid[i] = ufp_addr[8:5];
                        addr0_dirty[i] = ufp_addr[8:5];
                    end
                end
            end
            
            S_TAG_CHECK: begin
                if (dout0_tag[0] == addr_tag && dout0_valid[0]) begin
                    hit_way = 2'd0;
                    hit_val = 1'b1;
                end else if (dout0_tag[1] == addr_tag && dout0_valid[1]) begin
                    hit_way = 2'd1;
                    hit_val = 1'b1;
                end else if (dout0_tag[2] == addr_tag && dout0_valid[2]) begin
                    hit_way = 2'd2;
                    hit_val = 1'b1;
                end else if (dout0_tag[3] == addr_tag && dout0_valid[3]) begin
                    hit_way = 2'd3;
                    hit_val = 1'b1;
                end

                rcache_reg[0] = dout0_data[0];
                rcache_reg_32[0] = dout0_data[0][addr_offset[4:2]*32 +: 32];
                rcache_reg[1] = dout0_data[1];
                rcache_reg_32[1] = dout0_data[1][addr_offset[4:2]*32 +: 32];
                rcache_reg[2] = dout0_data[2];
                rcache_reg_32[2] = dout0_data[2][addr_offset[4:2]*32 +: 32];
                rcache_reg[3] = dout0_data[3];
                rcache_reg_32[3] = dout0_data[3][addr_offset[4:2]*32 +: 32];

                csb0_lru  = 1'b0;
                addr0_lru = addr_set;

                if (hit_val) begin
                    state_next = S_IDLE;
                    web0_lru  = 1'b0;
                    case (hit_way)
                        2'd0: din0_lru = {dout0_lru[2], 2'b00};
                        2'd1: din0_lru = {dout0_lru[2], 2'b10};
                        2'd2: din0_lru = {1'b0, dout0_lru[1], 1'b1};
                        2'd3: din0_lru = {1'b1, dout0_lru[1], 1'b1};
                    endcase
                    if (|ufp_rmask_reg) begin
                        ufp_resp = 1'b1;
                        ufp_rdata = rcache_reg_32[hit_way];

                        line_buffer_reg = rcache_reg[hit_way];
                        buffer_addr_reg = {addr_tag,addr_set};
                    end else if (|ufp_wmask_reg) begin
                        ufp_resp = 1'b1;
                        wcache_reg = rcache_reg[hit_way];
                        wcacheword_reg = wcache_reg[addr_offset[4:2]*32 +: 32];
                        for (integer b=0; b<4; b++) begin
                            if(ufp_wmask_reg[b]) wcacheword_reg[8*b +: 8] = ufp_wdata[8*b +: 8];
                        end
                        wcache_reg[addr_offset[4:2]*32 +: 32] = wcacheword_reg;

                        csb0_data[hit_way]  = 1'b0;
                        csb0_dirty[hit_way] = 1'b0;
                        web0_data[hit_way]  = 1'b0;
                        web0_dirty[hit_way] = 1'b0;
                        wmask0_data[hit_way] = '1;
                        addr0_data[hit_way]  = addr_set;
                        addr0_dirty[hit_way] = addr_set;

                        din0_data[hit_way]  = wcache_reg;
                        din0_dirty[hit_way] = 1'b1;
                    end
                end else begin
                    if (|ufp_rmask_reg || |ufp_wmask_reg) begin
                        if (dout0_dirty[lru_decode]) begin
                            state_next = S_WRITEBACK;
                            wdata_reg_next = rcache_reg[lru_decode];
                            waddr_reg_next = {dout0_tag[lru_decode], addr_set, 5'b0};
                        end else state_next = S_ALLOCATE;
                    end
                end
            end

            S_WRITEBACK: begin
                dfp_write = 1'b1;
                dfp_wdata = wdata_reg;
                dfp_addr  = waddr_reg;
                wdata_reg_next = wdata_reg;
                waddr_reg_next = waddr_reg;

                if (dfp_resp && dfp_write) state_next = S_ALLOCATE;
                else state_next = S_WRITEBACK;
            end

            S_ALLOCATE: begin
                dfp_addr = {addr_tag, addr_set, 5'b0};
                dfp_read = 1'b1;

                if (dfp_resp && dfp_read) begin
                    csb0_lru  = 1'b0;
                    addr0_lru = addr_set;
                    state_next = S_IDLE;
                    csb0_data[lru_decode]   = 1'b0;
                    csb0_tag[lru_decode]    = 1'b0;
                    csb0_valid[lru_decode]  = 1'b0;
                    csb0_dirty[lru_decode]  = 1'b0;
                    web0_data[lru_decode]   = 1'b0;
                    web0_tag[lru_decode]    = 1'b0;
                    web0_valid[lru_decode]  = 1'b0;
                    web0_dirty[lru_decode]  = 1'b0;
                    wmask0_data[lru_decode] = '1;
                    addr0_data[lru_decode]  = addr_set;
                    addr0_tag[lru_decode]   = addr_set;
                    addr0_valid[lru_decode] = addr_set;
                    addr0_dirty[lru_decode] = addr_set;
                    din0_data[lru_decode]   = dfp_rdata;
                    din0_tag[lru_decode]    = addr_tag;
                    din0_valid[lru_decode]  = 1'b1;
                    din0_dirty[lru_decode]  = (|ufp_wmask_reg);
                end else state_next = S_ALLOCATE;
            end
        endcase
    end

    always_ff @(posedge clk) begin
        if(rst) begin
            state     <= S_IDLE;
            wdata_reg <= 'x;
            waddr_reg <= 'x;
            addr_tag      <= '0;
            addr_set      <= '0;
            addr_offset   <= '0;
            ufp_rmask_reg <= '0;
            ufp_wmask_reg <= '0;

            line_buffer   <= '0;
            buffer_addr   <= '0;
        end 
        else begin
            if (state != S_IDLE && (ufp_rmask_reg != ufp_rmask)) state <= S_IDLE;
            else state <= state_next;
            wdata_reg <= wdata_reg_next;
            waddr_reg <= waddr_reg_next;
            addr_tag      <= ufp_addr[31:9];
            addr_set      <= ufp_addr[8:5];
            addr_offset   <= ufp_addr[4:0];
            if (state == S_IDLE) ufp_rmask_reg <= ufp_rmask;
            ufp_wmask_reg <= ufp_wmask;

            line_buffer   <= line_buffer_reg;
            buffer_addr   <= buffer_addr_reg;
        end
    end
endmodule