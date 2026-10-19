# Single-page diagram review — 2026-10-11

Primary artifact: `SLH_DSA_Accelerator_SoC_Single_Page.drawio`.

## Layout and editor checks

- One native editable draw.io page, 3200 × 2220: SoC left, expanded IP right, job FSM below both.
- Loaded the exact generated XML in diagrams.net through its supported compressed raw-file URL loader. The editor displayed the expected single page tab and complete diagram. This checks native import/rendering; a save/export round-trip was not performed.
- Fixed native HTML label clipping caused by additive padding in the bus and wrapper bars. Also widened the header tag and shortened SHAKE adapter labels after measuring native DOM overflow.
- Final editor DOM inspection found no diagram label with hidden overflow exceeding its client dimensions by more than one CSS pixel. Final captured console warning/error list was empty.
- Verified full-canvas layout with Fit Window; text detail requires zooming because this is a large single-page engineering drawing.
- XML references resolve, IDs are unique, no bitmap diagram nodes are embedded, and the connector geometry check reports no unrelated block interior crossings. The crossing check covers horizontal/vertical segments, not all possible overlaps.
- `diagrams-net-render-check.jpg` is the actual editor screenshot. `SLH_DSA_Single_Page.svg` and `.png` are generator previews, not editor exports.

## Technical content review

Reviewed against the current project `DESIGN_CONTEXT.md` and `BLOCK_INTERFACES_DRAFT.md`, with the draft's FIPS 205 algorithm responsibilities as the baseline.

- CPU handles driver, job submission, DMA and replay; the accelerator is intended to execute SLH-DSA.
- Separate FORS and XMSS tree controllers retain their supporting datapaths; one shared SHAKE256 instance services hash requests. Separate controllers do not establish simultaneous execution or doubled hash throughput.
- XMSS calls WOTS; hypertree scheduling is assigned to the top controller in this proposal.
- Message Processing owns PRFmsg/R, Hmsg and extraction of md/idx_tree/idx_leaf. Pure framing explicitly shows `0x00 || ctx_len || ctx || M`, with one-byte ctx_len. HashSLH-DSA support remains unresolved.
- Firmware-controlled second message pass for signing is a proposed replay contract, not a verified DMA capability.
- IP_DONE and DMA_DONE have different meanings; output RAM consumption requires the relevant transfer to finish.
- Verify can return status without a required TX payload. An invalid signature returns VERIFY_OK=0; execution/transport faults use ERROR.
- FSM is a proposed job-level lifecycle, not the complete algorithm FSM or an implemented RTL state machine. DRAIN encompasses required I/O, including input consumption for Verify.

## Limits

No new algorithm inconsistency was identified within this functional view. This is not proof of RTL correctness, FIPS compliance, performance, security or optimality. Parameter set, final operation scope, SHAKE ports/padding ownership, exact bus/stream contracts, RAM allocation, reset/abort behavior and security mechanisms still require specification and verification. A functional block may be implemented within another RTL module.

## Connection label readability update

Increased connection labels from 13 to 18 px and made them bold. Expanded label areas to 48 px high and centered wrapped text; regenerated the editable file and previews. Reopened the updated XML in diagrams.net: no hidden text overflow was detected, no console warnings/errors were captured, and label rectangles do not intersect functional block interiors. Architecture content was unchanged.

## JOB / I/O POLICY connectivity correction

The earlier figure omitted this block's control connections. Added Message Processing ↔ policy (replay/ready), Top Controller ↔ policy (job/state), and policy ↔ wrapper (replay/I/O status). These are functional control relationships, not finalized RTL signals. Top remains the job/completion owner; policy supports replay and I/O coordination. The host driver still configures DMA, and message bytes use RX/RAM/formatter rather than passing through this policy block. Regenerated XML and preview; connector geometry check finds no unrelated block crossings. The earlier browser screenshot predates this connectivity correction.

## Wider IP routing corridors

Expanded the single-page IP boundary by 300 drawing units. Added 120 units before the controller column and 180 units between that column and the datapath. Block sizes/text are retained, with the wrapper extended across the wider IP. Page width is now 3500 units; the FSM remains beneath both views. Regenerated and visually inspected the preview; native XML references and connector geometry checks pass. Earlier editor screenshots predate this layout update.

## Consolidated baseline validation

Updated the single-page diagram with accepted AXI4-Lite CSR, AXI4-Stream DMA–IP and AXI4 DMA–RAM paths. Clarified policy as a Top Controller responsibility, key/job storage as a logical view, engine-local ADRS and provisional SHAKE adapter. Loaded the regenerated XML in diagrams.net: final native overflow query returned no clipped labels and captured warning/error log list was empty. Updated `diagrams-net-render-check.jpg` is the actual editor view for this revision. XML reference/geometry checks pass. This supersedes the preceding screenshot age caveats. No RTL validation is implied.

## Three controller modes

Removed JOB/I/O Policy as a separate box; Top Controller owns replay/I/O coordination. Added separate KeyGen, Sign and Verify execution sequences, selected under the common lifecycle and returning to FINISH I/O, plus ERROR recovery. Page remains single, now 3500×3000. Native XML/connector checks pass with no unrelated block interior crossings. Reopened final XML in diagrams.net; overflow query and captured warning/error logs both returned empty lists. Updated screenshot records this revision. Mode rows are conceptual, not complete RTL state diagrams; common completion arrow summarizes expanded execution rather than bypassing it.

## drawio-skill concise redraw

Applied the user-invoked drawio-skill XML authoring and validation workflow. Preserved requested geometry for this focused readability change. Each functional module now has at most two short descriptive sentences; body text is 18 px. Added native parent-child subsystem containers and shortened bus/hash/wrapper titles. Detailed technical responsibilities remain in architecture notes. The skill validator reports 0 errors, 0 vertex overlaps and 14 warnings (on-line label rectangles and six shared FSM return/dispatch crossings); these are not a clean lint result. Native diagram text overflow and captured browser warning/error queries both returned empty lists. Screenshot updated. No draw.io CLI is installed; browser rendering verifies native XML, while PNG/SVG remain generator previews.

## Monochrome engineering style revision

Matched the supplied reference with square boxes, black connectors, centered module labels and white/light-gray fills. Solid lines denote data/request-result paths, dashed lines denote control/status/fault, and dotted lines denote the zoom reference. Module descriptions remain at most two short sentences. As requested, HOST / ACCELERATOR CONTRACT and INTEGRATION ITEMS TO SPECIFY are exceptions and contain detailed requirements and unresolved specifications. Message Processing explicitly limits R computation to Sign. No new architecture choice or verified RTL capability is implied.

Loaded the final editable XML in diagrams.net and inspected the rendered page. The final DOM check found no clipped labels; the captured browser warning/error list was empty (175 rendered SVG paths). The actual editor screenshot is diagrams-net-render-check.jpg; editor dark mode inverts the appearance, while SLH_DSA_Single_Page.png shows the intended white-background style. PNG/SVG are generator previews, not native editor exports.

The skill validator reports 0 errors, 0 vertex overlaps and 14 remaining warnings: eight edge-through-vertex warnings, primarily on-line label rectangles, and six crossings involving shared FSM dispatch/return routing. These remain readability/lint limitations; the file is not claimed to be warning-free. Native reference/orthogonal-segment geometry checks pass, but do not cover every possible visual overlap.

## Arrow/text correction

Moved prepare/digest, hash request/result and opcode labels beside vertical routes; moved XMSS command text below its route, shifted the command port clear of the boundary title, and shortened/raised the WOTS feedback label above its horizontal route. Label heights now follow wrapped text. Native label cells paint after connectors, matching SVG foreground order, so remaining on-line annotations mask the line rather than having it strike through text. No architectural relationship changed.

Regenerated and visually inspected IP_arrow_detail.png, then reopened final XML in diagrams.net: no clipped text and no captured browser warnings/errors. Updated actual editor screenshot. Structural validator: 0 errors, 11 warnings (5 through-vertex annotation warnings; 6 shared FSM crossings), 0 vertex overlaps. Remaining warnings are not claimed resolved.

## Full-page data/control convention and arrowhead clearance

Corrected DMA CSR to dashed control/status, consistently with IP CSR. AXI4 memory and AXI4-Stream remain solid data paths; dotted connection denotes zoom reference. AXI4-Lite still transports register data; the dashed convention describes its control-plane role, not electrical signaling. CPU/system interconnect connection is a combined bus attachment. Message-to-hash-service dashed request is command coordination; message payload uses local memory and formatter.

Moved all remaining SoC CSR/memory labels beside routes, adjusted RX/TX labels, and moved zoom/FSM annotations away from lines. Native full-page geometric check reports zero connector/connection-label rectangle intersections. Tested actual diagrams.net SVG M/L path segments against the same 25 absolute native label rectangles, including arrowhead paths: initial test caught a TX arrowhead collision; moved TX label and reran. Final rendered_arrow_label_check.json reports 123 paths checked, zero intersections and zero clipped text. Captured browser warning/error list empty. Actual screenshot updated. Checks do not establish pixel-perfect behavior in other draw.io versions or themes.

Skill validator now reports 0 errors, 0 through-vertex warnings, 0 vertex overlaps and 6 remaining shared FSM dispatch/return edge crossings. These edge-to-edge crossings remain; they do not cross label boxes. No architecture behavior changed.

## FSM line-style revision

Normal FSM lifecycle, mode dispatch, operation steps, completion and acknowledge transitions now use solid black lines. Fault and recovery routes use dashed red (#C62828); architecture-view conventions are unchanged. Updated legend and regenerated previews. XML assertions checked FSM edge styles; native diagrams.net paths confirm both error/recovery routes render red with dash pattern 12 8. No clipped text or captured browser warnings/errors. Existing connector-label geometry assertion passes; shared FSM edge crossings remain.

## External SRAM and full AXI4 revision — 2026-10-14

Replaced direct System Data RAM attachment with external SRAM verification model → SRAM controller → full AXI4 interconnect. SRAM model/device timing remains unselected; this is a functional architecture, not controller RTL or a tested memory model. Updated DMA CSR, IP CSR, wrapper and associated annotations from AXI4-Lite to full AXI4; DMA–IP remains AXI4-Stream. Local accelerator BRAM remains. CSR paths dashed for control-plane role even though they carry AXI4 register transactions.

Regenerated native XML and previews; connector/label rectangle intersection assertion passes. Reopened final XML in diagrams.net: 179 rendered paths, no clipped labels, no captured browser warnings/errors. Updated screenshot and SoC detail. Six shared FSM crossing warnings remain. Existing CPU/DMA IP protocol compatibility still requires inspection; full AXI4 is the target interface, not a verified vendor-IP capability.

## Spacious supervisor-style layout

Expanded page to 4900×3600 and SoC view to a wide horizontal full-AXI4 backbone. CPU and SRAM/controller above; DMA and accelerator below; AXI4-to-APB bridge, explicit APB bus, generic peripheral and external device in a separate right-hand column. Expanded overview geometry by 35%, shifted IP detail right, and shifted complete FSM down 500 units. No interface behavior changed. Regenerated previews and native XML. Native connector/label intersection assertions pass; diagrams.net final overflow inspection found no clipped labels. Skill validator results retained in skill-validation.txt; edge crossings remain separate from label collisions.
