# Editable SLH-DSA accelerator diagrams

Open **SLH_DSA_Accelerator_SoC_Single_Page.drawio** in diagrams.net / draw.io using **File → Open From → Device**. The file contains native editable shapes, text, and attached connectors. It contains no rasterized diagram nodes.

## Primary single-page layout

The primary file places the SoC architecture on the left, the expanded SLH-DSA IP on the right, and the job FSM below both. All three regions belong to one editable page. Preview: `SLH_DSA_Single_Page.png` / `.svg`. Regenerate with `python build_single_page.py`; this also regenerates the older files. Regeneration overwrites generated artifacts, so preserve manual edits separately.

## Older three-page version

`SLH_DSA_Accelerator_SoC.drawio` is retained as the earlier three-page alternative:

1. **SoC integration:** host CPU, program memory, system data memory, central system interconnect, DMA, and SLH-DSA IP. DMA control and memory interfaces are shown separately; RX and TX streams connect directly to the IP.
2. **Accelerator architecture:** combined controller and datapath view. Controller is on the left; FORS/XMSS/WOTS datapaths and shared SHAKE service are at the upper right; local bus and storage are below; SoC wrapper is at the bottom.
3. **Controller FSM:** job lifecycle, fault/recovery transitions, algorithm ownership, and shared-service responsibilities.

Each page has a matching SVG and PNG preview. These previews are generated from the same geometry and content as the draw.io file, using the supplied Python generator; they are not exports made by the draw.io application. Browser/editor text wrapping may differ slightly.

## Architecture status

The five PNGs in the parent directory were inspected as visual references. Their shared TreeHash controller represents an earlier option. This document follows the later choice in `design/slh-dsa/DESIGN_CONTEXT.md`: separate FORS and XMSS tree controllers, their own supporting datapaths, and one shared SHAKE256 core.

Message Processing, hypertree scheduling, command/result ownership, RAM interfaces, Pure framing, and firmware-controlled DMA replay follow the functional proposal in `design/slh-dsa/BLOCK_INTERFACES_DRAFT.md`. These are proposed responsibilities, not finalized RTL module boundaries or verified interfaces. KeyGen/Sign/Verify are shown as the design target; final implementation scope remains open.

The memory-service note summarizes the RAM connections for all engine datapaths; the picture does not draw a separate wire for every client. Core-specific ports, bit widths, buffer capacities, clock/reset, address maps, security policies, and exact error behavior remain to be specified. Diagrams do not establish RTL correctness, timing, performance, or FIPS validation.

## Editing and regeneration

- Edit block text by double-clicking it; all labels are English.
- Move blocks and reconnect arrows using draw.io's standard handles. Long connectors contain editable waypoints; adjust these if moving a block substantially.
- Page backgrounds and region boundaries are also editable native shapes. Use **Arrange → To Back** if rearranging them.
- Save the edited `.drawio` file as your working source. Running `build_diagrams.py` again overwrites the generated file and previews; it does not incorporate manual draw.io edits.
- Regenerate with Python 3 and `rsvg-convert`: `python build_diagrams.py`.

## Checks performed

The XML was reparsed; IDs are unique within each page; every parent/source/target reference resolves; there are no embedded bitmap nodes. Orthogonal connector segments were checked against unrelated block interiors, and all three preview images were visually inspected. Results are in `validation.json`. The single-page XML was loaded and rendered in diagrams.net. Native text overflow was corrected and rechecked; no console warnings/errors were captured in the final check. An editor save/export round-trip has not been performed. See [DISPLAY_AND_CONTENT_REVIEW.md](DISPLAY_AND_CONTENT_REVIEW.md) and the actual editor screenshot `diagrams-net-render-check.jpg`.

## Consolidated protocol and responsibility baseline

See [ARCHITECTURE_CONSOLIDATION.md](../../ARCHITECTURE_CONSOLIDATION.md) for the accepted AXI protocol split and the distinction between functional boxes and RTL modules. The primary single-page file includes this update. The retained older three-page SoC view is historical and does not carry every newer protocol annotation.

## Generator location after workspace cleanup

Run `python3 scripts/diagrams/build_single_page.py` from the repository root. Source scripts live in `scripts/diagrams/`; outputs stay in this directory. The single-page file is the current entry point; numbered views and the three-page file are supporting/older views.
