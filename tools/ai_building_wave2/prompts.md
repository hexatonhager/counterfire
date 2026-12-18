# Counterfire building AI wave 2: prompts

Use one ref image per prompt. Save each answer as `out/<id>.png` (1024x1024 PNG, exactly the id shown).
Do not add a second reference image; one image and its prompt per request keeps results consistent.

## 01. 01_house_01_intact

- Ref image: `tools/ai_building_wave2/refs/01_house_01_intact_ref.png`
- Source cell: `art/buildings/house_01/house_01_roof_states.png` cell 448x400, column 0, row 0 (intact)
- Save answer as: `tools/ai_building_wave2/out/01_house_01_intact.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the flat roof of a small two-storey house with a flat roof, a round water tank, a solar water heater, a skylight and two air-conditioning units seen straight from above. Keep the exact roof outline and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, water tank, skylight, dome and awning in the same place. Do not add, remove or change any structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear that still read when shrunk to 224x200 pixels.

## 02. 02_house_01_ruined

- Ref image: `tools/ai_building_wave2/refs/02_house_01_ruined_ref.png`
- Source cell: `art/buildings/house_01/house_01_roof_states.png` cell 448x400, column 4, row 0 (ruined)
- Save answer as: `tools/ai_building_wave2/out/02_house_01_ruined.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the ruined, collapsed roof of a small two-storey house with a flat roof, a round water tank, a solar water heater, a skylight and two air-conditioning units seen straight from above. Keep the exact same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and debris inside and just outside the footprint, scorch marks and dust, keeping the same overall silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and readable damage details when shrunk to 224x200 pixels.

## 03. 03_house_02_intact

- Ref image: `tools/ai_building_wave2/refs/03_house_02_intact_ref.png`
- Source cell: `art/buildings/house_02/house_02_roof_states.png` cell 544x448, column 0, row 0 (intact)
- Save answer as: `tools/ai_building_wave2/out/03_house_02_intact.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the flat roof of a two-storey brick house with a flat roof, a roof access hatch, a skylight, a water tank and a vent seen straight from above. Keep the exact roof outline and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, water tank, skylight, dome and awning in the same place. Do not add, remove or change any structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear that still read when shrunk to 272x224 pixels.

## 04. 04_house_02_ruined

- Ref image: `tools/ai_building_wave2/refs/04_house_02_ruined_ref.png`
- Source cell: `art/buildings/house_02/house_02_roof_states.png` cell 544x448, column 4, row 0 (ruined)
- Save answer as: `tools/ai_building_wave2/out/04_house_02_ruined.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the ruined, collapsed roof of a two-storey brick house with a flat roof, a roof access hatch, a skylight, a water tank and a vent seen straight from above. Keep the exact same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and debris inside and just outside the footprint, scorch marks and dust, keeping the same overall silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and readable damage details when shrunk to 272x224 pixels.

## 05. 05_house_03_intact

- Ref image: `tools/ai_building_wave2/refs/05_house_03_intact_ref.png`
- Source cell: `art/buildings/house_03/house_03_roof_states.png` cell 640x416, column 0, row 0 (intact)
- Save answer as: `tools/ai_building_wave2/out/05_house_03_intact.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the flat roof of a wide single-storey house with a flat roof, a roof access hatch, a skylight, a water tank and a vent seen straight from above. Keep the exact roof outline and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, water tank, skylight, dome and awning in the same place. Do not add, remove or change any structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear that still read when shrunk to 320x208 pixels.

## 06. 06_house_03_ruined

- Ref image: `tools/ai_building_wave2/refs/06_house_03_ruined_ref.png`
- Source cell: `art/buildings/house_03/house_03_roof_states.png` cell 640x416, column 4, row 0 (ruined)
- Save answer as: `tools/ai_building_wave2/out/06_house_03_ruined.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the ruined, collapsed roof of a wide single-storey house with a flat roof, a roof access hatch, a skylight, a water tank and a vent seen straight from above. Keep the exact same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and debris inside and just outside the footprint, scorch marks and dust, keeping the same overall silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and readable damage details when shrunk to 320x208 pixels.

## 07. 07_corner_shop_intact

- Ref image: `tools/ai_building_wave2/refs/07_corner_shop_intact_ref.png`
- Source cell: `art/buildings/corner_shop/corner_shop_roof_states.png` cell 544x480, column 0, row 0 (intact)
- Save answer as: `tools/ai_building_wave2/out/07_corner_shop_intact.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the flat roof of a corner shop with a flat roof, a striped awning along the front, a green sign board, a skylight and two air-conditioning units seen straight from above. Keep the exact roof outline and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, water tank, skylight, dome and awning in the same place. Do not add, remove or change any structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear that still read when shrunk to 272x240 pixels.

## 08. 08_corner_shop_ruined

- Ref image: `tools/ai_building_wave2/refs/08_corner_shop_ruined_ref.png`
- Source cell: `art/buildings/corner_shop/corner_shop_roof_states.png` cell 544x480, column 4, row 0 (ruined)
- Save answer as: `tools/ai_building_wave2/out/08_corner_shop_ruined.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the ruined, collapsed roof of a corner shop with a flat roof, a striped awning along the front, a green sign board, a skylight and two air-conditioning units seen straight from above. Keep the exact same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and debris inside and just outside the footprint, scorch marks and dust, keeping the same overall silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and readable damage details when shrunk to 272x240 pixels.

## 09. 09_apartment_block_intact

- Ref image: `tools/ai_building_wave2/refs/09_apartment_block_intact_ref.png`
- Source cell: `art/buildings/apartment_block/apartment_block_roof_states.png` cell 736x544, column 0, row 0 (intact)
- Save answer as: `tools/ai_building_wave2/out/09_apartment_block_intact.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the flat roof of an apartment block with a flat roof, three round water tanks, two roof access hatches, skylights, vents and air-conditioning units seen straight from above. Keep the exact roof outline and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, water tank, skylight, dome and awning in the same place. Do not add, remove or change any structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear that still read when shrunk to 368x272 pixels.

## 10. 10_apartment_block_ruined

- Ref image: `tools/ai_building_wave2/refs/10_apartment_block_ruined_ref.png`
- Source cell: `art/buildings/apartment_block/apartment_block_roof_states.png` cell 736x544, column 4, row 0 (ruined)
- Save answer as: `tools/ai_building_wave2/out/10_apartment_block_ruined.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the ruined, collapsed roof of an apartment block with a flat roof, three round water tanks, two roof access hatches, skylights, vents and air-conditioning units seen straight from above. Keep the exact same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and debris inside and just outside the footprint, scorch marks and dust, keeping the same overall silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and readable damage details when shrunk to 368x272 pixels.

## 11. 11_warehouse_intact

- Ref image: `tools/ai_building_wave2/refs/11_warehouse_intact_ref.png`
- Source cell: `art/buildings/warehouse/warehouse_roof_states.png` cell 800x544, column 0, row 0 (intact)
- Save answer as: `tools/ai_building_wave2/out/11_warehouse_intact.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the flat roof of a warehouse with a corrugated metal roof, two rows of skylights, a ridge line with round vents and a small access hatch seen straight from above. Keep the exact roof outline and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, water tank, skylight, dome and awning in the same place. Do not add, remove or change any structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear that still read when shrunk to 400x272 pixels.

## 12. 12_warehouse_ruined

- Ref image: `tools/ai_building_wave2/refs/12_warehouse_ruined_ref.png`
- Source cell: `art/buildings/warehouse/warehouse_roof_states.png` cell 800x544, column 4, row 0 (ruined)
- Save answer as: `tools/ai_building_wave2/out/12_warehouse_ruined.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the ruined, collapsed roof of a warehouse with a corrugated metal roof, two rows of skylights, a ridge line with round vents and a small access hatch seen straight from above. Keep the exact same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and debris inside and just outside the footprint, scorch marks and dust, keeping the same overall silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and readable damage details when shrunk to 400x272 pixels.

## 13. 13_school_intact

- Ref image: `tools/ai_building_wave2/refs/13_school_intact_ref.png`
- Source cell: `art/buildings/school/school_roof_states.png` cell 736x480, column 0, row 0 (intact)
- Save answer as: `tools/ai_building_wave2/out/13_school_intact.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the flat roof of a school with a flat roof, two roof access hatches, two skylights, three round water tanks and a blue sign board seen straight from above. Keep the exact roof outline and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, water tank, skylight, dome and awning in the same place. Do not add, remove or change any structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear that still read when shrunk to 368x240 pixels.

## 14. 14_school_ruined

- Ref image: `tools/ai_building_wave2/refs/14_school_ruined_ref.png`
- Source cell: `art/buildings/school/school_roof_states.png` cell 736x480, column 4, row 0 (ruined)
- Save answer as: `tools/ai_building_wave2/out/14_school_ruined.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the ruined, collapsed roof of a school with a flat roof, two roof access hatches, two skylights, three round water tanks and a blue sign board seen straight from above. Keep the exact same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and debris inside and just outside the footprint, scorch marks and dust, keeping the same overall silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and readable damage details when shrunk to 368x240 pixels.

## 15. 15_mosque_intact

- Ref image: `tools/ai_building_wave2/refs/15_mosque_intact_ref.png`
- Source cell: `art/buildings/mosque/mosque_roof_states.png` cell 672x608, column 0, row 0 (intact)
- Save answer as: `tools/ai_building_wave2/out/15_mosque_intact.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the flat roof of a mosque with a flat roof, a large round dome in the centre, a small square roof structure with a round vent, a skylight and a vent seen straight from above. Keep the exact roof outline and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, water tank, skylight, dome and awning in the same place. Do not add, remove or change any structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear that still read when shrunk to 336x304 pixels.

## 16. 16_mosque_ruined

- Ref image: `tools/ai_building_wave2/refs/16_mosque_ruined_ref.png`
- Source cell: `art/buildings/mosque/mosque_roof_states.png` cell 672x608, column 4, row 0 (ruined)
- Save answer as: `tools/ai_building_wave2/out/16_mosque_ruined.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the ruined, collapsed roof of a mosque with a flat roof, a large round dome in the centre, a small square roof structure with a round vent, a skylight and a vent seen straight from above. Keep the exact same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and debris inside and just outside the footprint, scorch marks and dust, keeping the same overall silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and readable damage details when shrunk to 336x304 pixels.

## 17. 17_clinic_intact

- Ref image: `tools/ai_building_wave2/refs/17_clinic_intact_ref.png`
- Source cell: `art/buildings/clinic/clinic_roof_states.png` cell 608x480, column 0, row 0 (intact)
- Save answer as: `tools/ai_building_wave2/out/17_clinic_intact.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the flat roof of a clinic with a flat roof, a large round green medical cross emblem in the centre, a green sign board along the front, two air-conditioning units, a skylight and a vent seen straight from above. Keep the exact roof outline and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, water tank, skylight, dome and awning in the same place. Do not add, remove or change any structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear that still read when shrunk to 304x240 pixels.

## 18. 18_clinic_ruined

- Ref image: `tools/ai_building_wave2/refs/18_clinic_ruined_ref.png`
- Source cell: `art/buildings/clinic/clinic_roof_states.png` cell 608x480, column 4, row 0 (ruined)
- Save answer as: `tools/ai_building_wave2/out/18_clinic_ruined.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the ruined, collapsed roof of a clinic with a flat roof, a large round green medical cross emblem in the centre, a green sign board along the front, two air-conditioning units, a skylight and a vent seen straight from above. Keep the exact same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and debris inside and just outside the footprint, scorch marks and dust, keeping the same overall silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and readable damage details when shrunk to 304x240 pixels.

## 19. 19_police_post_intact

- Ref image: `tools/ai_building_wave2/refs/19_police_post_intact_ref.png`
- Source cell: `art/buildings/police_post/police_post_roof_states.png` cell 480x416, column 0, row 0 (intact)
- Save answer as: `tools/ai_building_wave2/out/19_police_post_intact.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the flat roof of a police post with a flat roof, a blue sign board along the front, a ring of sandbags around a roof position, a skylight, a vent and an air-conditioning unit seen straight from above. Keep the exact roof outline and footprint edges, the parapet, the roof surface, and every hatch, vent, air-conditioning unit, water tank, skylight, dome and awning in the same place. Do not add, remove or change any structures. No people, no vehicles, no ground shadow. The roof must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges, roof materials, stains and wear that still read when shrunk to 240x208 pixels.

## 20. 20_police_post_ruined

- Ref image: `tools/ai_building_wave2/refs/20_police_post_ruined_ref.png`
- Source cell: `art/buildings/police_post/police_post_roof_states.png` cell 480x416, column 4, row 0 (ruined)
- Save answer as: `tools/ai_building_wave2/out/20_police_post_ruined.png`

Prompt:

> Redraw this top-down game sprite as a detailed, realistic military illustration. Keep exactly the same top-down orthographic camera, the same orientation as the reference, the same overall design, footprint, proportions, silhouette and colour palette as the reference. The reference is the ruined, collapsed roof of a police post with a flat roof, a blue sign board along the front, a ring of sandbags around a roof position, a skylight, a vent and an air-conditioning unit seen straight from above. Keep the exact same roof outline, footprint edges and wall positions. Show a destroyed roof: collapsed roof slabs, dark holes into the rooms below, broken beams, exposed floor and furniture, rubble and debris inside and just outside the footprint, scorch marks and dust, keeping the same overall silhouette and footprint as the reference. No people, no vehicles, no ground shadow. The building must be fully inside the frame, centred, with a wide empty margin. Single flat solid background colour #00A0E0, no ground, no shadow, no text, no border, no watermark, no UI. Crisp edges and readable damage details when shrunk to 240x208 pixels.
