`ifndef AXI4_MASTER_MONITOR_SV
`define AXI4_MASTER_MONITOR_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class axi4_master_monitor extends uvm_monitor;
    `uvm_component_utils(axi4_master_monitor)

    virtual axi4_if vif;
    int unsigned master_id;
    uvm_analysis_port #(axi4_seq_item) ap;

    typedef struct {
        logic [31:0] addr;
        logic [3:0]  id;
        logic [7:0]  len;
        logic [2:0]  size;
        logic [1:0]  burst;
    } ax_info_t;

    typedef struct {
        logic [31:0] data;
        logic [3:0]  strb;
        logic        last;
    } w_beat_t;

    typedef struct {
        logic [3:0]  id;
        logic [31:0] data;
        logic [1:0]  resp;
        logic        last;
    } r_beat_t;

    ax_info_t aw_q[$];
    w_beat_t  w_q[$];
    ax_info_t ar_q[$];
    r_beat_t  r_q[$];

    function new(string name = "axi4_master_monitor", uvm_component parent = null);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual axi4_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "Virtual interface not found for axi4_master_monitor")
    endfunction

    task run_phase(uvm_phase phase);
        @(posedge vif.resetn);
        forever begin
            @(posedge vif.clk);
            if (!vif.resetn) begin
                aw_q.delete();
                w_q.delete();
                ar_q.delete();
                r_q.delete();
                continue;
            end

            if (vif.awvalid && vif.awready) begin
                ax_info_t info;
                info.addr  = vif.awaddr;
                info.id    = vif.awid;
                info.len   = vif.awlen;
                info.size  = vif.awsize;
                info.burst = vif.awburst;
                aw_q.push_back(info);
            end

            if (vif.wvalid && vif.wready) begin
                w_beat_t wb;
                wb.data = vif.wdata;
                wb.strb = vif.wstrb;
                wb.last = vif.wlast;
                w_q.push_back(wb);
            end

            if (vif.bvalid && vif.bready) begin
                axi4_seq_item tr;
                ax_info_t aw;
                int cnt;
                if (aw_q.size() == 0) begin
                    `uvm_error("MON_AW_EMPTY", $sformatf("M%0d observed B without AW", master_id))
                end else begin
                    aw = aw_q.pop_front();
                    tr = axi4_seq_item::type_id::create("mon_wr_tr");
                    tr.master_id = master_id;
                    tr.is_write  = 1'b1;
                    tr.addr      = aw.addr;
                    tr.id        = aw.id;
                    tr.len       = aw.len;
                    tr.size      = aw.size;
                    tr.burst     = aw.burst;
                    tr.bid       = vif.bid;
                    tr.bresp     = vif.bresp;

                    cnt = (w_q.size() >= (aw.len + 1)) ? (aw.len + 1) : w_q.size();
                    tr.wdata = new[cnt];
                    tr.wstrb = new[cnt];
                    for (int i = 0; i < cnt; i++) begin
                        w_beat_t wb = w_q.pop_front();
                        tr.wdata[i] = wb.data;
                        tr.wstrb[i] = wb.strb;
                    end
                    ap.write(tr);
                end
            end

            if (vif.arvalid && vif.arready) begin
                ax_info_t info;
                info.addr  = vif.araddr;
                info.id    = vif.arid;
                info.len   = vif.arlen;
                info.size  = vif.arsize;
                info.burst = vif.arburst;
                ar_q.push_back(info);
            end

            if (vif.rvalid && vif.rready) begin
                r_beat_t rb;
                rb.id   = vif.rid;
                rb.data = vif.rdata;
                rb.resp = vif.rresp;
                rb.last = vif.rlast;
                r_q.push_back(rb);

                if (vif.rlast) begin
                    if (ar_q.size() == 0) begin
                        `uvm_error("MON_AR_EMPTY", $sformatf("M%0d observed RLAST without AR", master_id))
                    end else begin
                        ax_info_t ar = ar_q.pop_front();
                        axi4_seq_item tr = axi4_seq_item::type_id::create("mon_rd_tr");
                        int cnt = r_q.size();
                        tr.master_id = master_id;
                        tr.is_write  = 1'b0;
                        tr.addr      = ar.addr;
                        tr.id        = ar.id;
                        tr.len       = ar.len;
                        tr.size      = ar.size;
                        tr.burst     = ar.burst;
                        tr.rdata     = new[cnt];
                        tr.rresp     = new[cnt];
                        tr.rlast     = new[cnt];
                        for (int i = 0; i < cnt; i++) begin
                            r_beat_t rbeat = r_q.pop_front();
                            tr.rid      = rbeat.id;
                            tr.rdata[i] = rbeat.data;
                            tr.rresp[i] = rbeat.resp;
                            tr.rlast[i] = rbeat.last;
                        end
                        ap.write(tr);
                    end
                end
            end
        end
    endtask

endclass

`endif
