        // Port of LiquidGlass 1.0.0 content.sksl heldSource, heldMirror, ink pass.
        // Apache-2.0, Copyright 2026 Shayan. See ../../../LiquidGlass-NOTICE.txt.
        let width = max(bevel*mix(0.30,1.0,i.p0.z),0.001);
        let u = clamp(depth / width,0.0,1.0);
        let held_map = select(u, 1.3*u-0.29, u<0.5);
        let corner = smoothstep(0.0, 0.7, abs(nrm.x));
        let mirrored = 1.0+(1.0-u)*0.4;
        let fold = corner * presence * clamp(i.p0.z,0.0,1.0);
        let mapped = mix(u, mix(held_map,mirrored,fold),presence);
        let shift = select(0.0,mapped*width-depth,depth<width)*smoothstep(0.0,1.5,depth);
        let zone = (1.0-smoothstep(0.45,0.55,u))*presence;
        let delta = mix(0.03,0.05,fold)*width*0.5*zone;
        let base_uv = c.p-c.q*(0.12*presence);
        let srcg=base_uv-nrm*shift;
        let srcr=base_uv-nrm*(shift+mix(delta,-delta,1.0-fold));
        let srcb=base_uv-nrm*mix(max(shift-delta,0.0),shift+delta,1.0-fold);
        let bend=abs(shift);
