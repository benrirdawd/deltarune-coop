// DELTARUNE Multiplayer - overworld: positions, ghosts, character sprites, shared story state.

function mp_world_init()
{
    global.mp_swapcache = ds_map_create();
    global.mp_pos_force = 0;
    global.mp_pos_last = "";
    global.mp_pos_time = 0;
    global.mp_my_spr = -1;
    global.mp_my_img = 0;
    global.mp_my_x = 0;
    global.mp_my_y = 0;
    global.mp_my_xs = 1;
    global.mp_my_ys = 1;
    global.mp_my_drawn = 0;
    global.mp_need_warp = 0;
    global.mp_open_wait = 0;
    global.mp_open_held = 0;
    global.mp_puz = {};         // shared puzzle objects: "room:xstart:ystart" -> [x, y]
    global.mp_puz_remote = 0;   // running another player's switch press
    global.mp_puz_sw = {};      // switch presses that leave a state, per room: "room" -> [[obj, xs, ys, facing], ...]
    global.mp_puz_sw_room = -1; // the room whose presses were played back (on entering it)
    global.mp_puz_sw_objs = [asset_get_index("obj_darkeyepuzzle_switch"), asset_get_index("obj_suitspuzz_button")];
    global.mp_puz_tile_objs = [asset_get_index("obj_glowtile"), asset_get_index("obj_blocktile")];
    global.mp_warp_delay = 0;
    global.mp_pos_fast_until = 0;
    global.mp_fol_mask = 0;     // party followers drawn this frame, by the character shown
    global.mp_swap_prev = 1;
    global.mp_swap_fade = -1;       // [sprite, frame, x, y, xscale, yscale, start time]
    global.mp_swap_told = 0;
    global.mp_fol_last = 0;
    global.mp_room_prev = -1;      // the room I was in before this one
    global.mp_room_walked = 0;     // I came into this room myself (a door), not by a warp
    global.mp_room_own_t = -99999; // when I last told the others I changed rooms
    global.mp_follow = -1;         // [player, room, x, y, state bits]: rooms together, go there when free
    mp_vars_init();
}

// ---------------------------------------------------------------- sprite swapping

function mp_sprite_char(spr)
{
    if (!sprite_exists(spr))
        return 0;
    var n = sprite_get_name(spr);
    if (string_pos("spr_kris", n) == 1)
        return 1;
    if (string_pos("spr_susie", n) == 1)
        return 2;
    if (string_pos("spr_ralsei", n) == 1)
        return 3;
    if (string_pos("spr_noelle", n) == 1)
        return 4;
    return 0;
}

function mp_try_sprite(name)
{
    var s = asset_get_index(name);
    if (s >= 0 && asset_get_type(name) == asset_sprite)
        return s;
    return -1;
}

// Facing direction ("d", "l", "r", "u" or "") of a party member's walking sprite.
function mp_sprite_dir(n, fromc)
{
    // Named walk sprites (Noelle's, and special ones like spr_kris_walk_left_church).
    if (string_pos("_walk_down", n) > 0)
        return "d";
    if (string_pos("_walk_left", n) > 0)
        return "l";
    if (string_pos("_walk_right", n) > 0)
        return "r";
    if (string_pos("_walk_up", n) > 0)
        return "u";
    if (fromc == 4)
        return "";
    var c = string_char_at(string_delete(n, 1, string_length("spr_" + mp_char_prefix(fromc))), 1);
    if (c == "d" || c == "l" || c == "r" || c == "u")
        return c;
    // Other walking variants: spr_kris_walkd_hold, spr_kris_walk_bow_right_can, ...
    var w = string_pos("_walk", n);
    if (w > 0)
    {
        var rest = string_delete(n, 1, w + 4);
        var c2 = string_char_at(rest, 1);
        if (c2 == "d" || c2 == "l" || c2 == "r" || c2 == "u")
            return c2;
        if (string_pos("_left", rest) > 0)
            return "l";
        if (string_pos("_right", rest) > 0)
            return "r";
        if (string_pos("_down", rest) > 0)
            return "d";
        if (string_pos("_up", rest) > 0)
            return "u";
    }
    return "";
}

// Plain walking sprite of character toc facing dirc, for the current world (dark/light).
function mp_walk_sprite(toc, dirc)
{
    var found = -1;
    var wn = "down";
    if (dirc == "l")
        wn = "left";
    if (dirc == "r")
        wn = "right";
    if (dirc == "u")
        wn = "up";
    // Susie has Light World walking sprites from Chapter 2 on (Ralsei has none: his own are used).
    if (toc == 2 && !global.darkzone)
    {
        found = mp_try_sprite("spr_susie_walk_" + wn + "_lw");
        if (found >= 0)
            return found;
    }
    if (toc == 4)
    {
        var w = "down";
        if (dirc == "l")
            w = "left";
        if (dirc == "r")
            w = "right";
        if (dirc == "u")
            w = "up";
        if (global.darkzone)
            found = mp_try_sprite("spr_noelle_walk_" + w + "_dw");
        if (found < 0)
            found = mp_try_sprite("spr_noelle_walk_" + w + "_lw");
        if (found < 0)
            found = mp_try_sprite("spr_noelle_walk_" + w + "_dw");
        return found;
    }
    var tp = "spr_" + mp_char_prefix(toc);
    if (global.darkzone)
        found = mp_try_sprite(tp + dirc + "_dark");
    if (found < 0)
        found = mp_try_sprite(tp + dirc);
    if (found < 0)
        found = mp_try_sprite(tp + dirc + "_dark");
    return found;
}

// Maps a sprite of one party member onto the equivalent sprite of another
// (e.g. spr_krisr_dark -> spr_susier_dark, spr_noelle_walk_up_dw). Falls back to the
// plain walking sprite in the same direction, then to the original sprite.
function mp_swap_sprite(spr, fromc, toc)
{
    if (fromc == toc || fromc == 0 || !sprite_exists(spr))
        return spr;
    var key = (spr * 8) + toc;
    if (ds_map_exists(global.mp_swapcache, key))
        return ds_map_find_value(global.mp_swapcache, key);
    var res = spr;
    var n = sprite_get_name(spr);
    var fp = "spr_" + mp_char_prefix(fromc);
    var tp = "spr_" + mp_char_prefix(toc);
    var found = -1;
    if (string_pos(fp, n) == 1)
    {
        if (fromc != 4 && toc != 4)
        {
            var rest = string_delete(n, 1, string_length(fp));
            if (toc == 2 && !global.darkzone && (rest == "r" || rest == "l" || rest == "u" || rest == "d"))
                found = mp_walk_sprite(toc, rest);
            if (found < 0)
                found = mp_try_sprite(tp + rest);
            if (found < 0 && string_pos("_dark", rest) > 0)
                found = mp_try_sprite(tp + string_replace(rest, "_dark", ""));
            if (found < 0 && string_pos("_dark", rest) == 0)
                found = mp_try_sprite(tp + rest + "_dark");
        }
        var dirc = mp_sprite_dir(n, fromc);
        if (found < 0 && dirc != "")
            found = mp_walk_sprite(toc, dirc);
        if (found >= 0)
            res = found;
    }
    ds_map_set(global.mp_swapcache, key, res);
    return res;
}

// Draws an instance with its sprite swapped to another character, feet-aligned.
function mp_draw_swapped(spr, img, xx, yy, xs, ys, col, alpha, record)
{
    var o = sprite_index;
    var ox = xx + (xs * ((sprite_get_width(o) / 2) - sprite_get_xoffset(o)));
    var oy = yy + (ys * (sprite_get_height(o) - sprite_get_yoffset(o)));
    var dx = ox - (xs * ((sprite_get_width(spr) / 2) - sprite_get_xoffset(spr)));
    var dy = oy - (ys * (sprite_get_height(spr) - sprite_get_yoffset(spr)));
    var fr = img;
    var nf = sprite_get_number(spr);
    if (nf > 0)
        fr = floor(img) mod nf;
    draw_sprite_ext(spr, fr, dx, dy, xs, ys, 0, col, alpha);
    global.mp_swap_drawn = [spr, fr, dx, dy];
    if (record)
    {
        global.mp_my_spr = spr;
        global.mp_my_img = fr;
        global.mp_my_x = dx;
        global.mp_my_y = dy;
        global.mp_my_xs = xs;
        global.mp_my_ys = ys;
        global.mp_my_drawn = global.mp_frame;
    }
}

// Replaces draw_self() in obj_mainchara's Draw event. xoff: horizontal shake offset some
// chapters add (Chapter 4 draws Kris with draw_sprite_ext(..., x + tower_shake_xoffset, ...)).
function mp_draw_mainchara(xoff)
{
    if (!variable_global_exists("mp_inited"))
    {
        draw_sprite_ext(sprite_index, image_index, x + xoff, y, image_xscale, image_yscale, image_angle, image_blend, image_alpha);
        return;
    }
    var spr = sprite_index;
    if (mp_on() && mp_swaps_enabled())
    {
        var me = global.mp_cfg_char;
        var src = mp_sprite_char(sprite_index);
        if (src == 1 && me != 1)
            spr = mp_swap_sprite(sprite_index, 1, me);
    }
    mp_draw_swapped(spr, image_index, x + xoff, y, image_xscale, image_yscale, image_blend, image_alpha, true);
}

// Chapter 5's "weird mode" draws Kris with draw_sprite (unscaled, at a shaking spot): the same, as
// my character.
function mp_draw_mainchara_plain(xx, yy)
{
    if (!variable_global_exists("mp_inited"))
    {
        draw_sprite(sprite_index, image_index, xx, yy);
        return;
    }
    var spr = sprite_index;
    if (mp_on() && mp_swaps_enabled())
    {
        var me = global.mp_cfg_char;
        if (mp_sprite_char(sprite_index) == 1 && me != 1)
            spr = mp_swap_sprite(sprite_index, 1, me);
    }
    mp_draw_swapped(spr, image_index, xx, yy, 1, 1, c_white, draw_get_alpha(), true);
}

// Draw event for party followers.
function mp_draw_caterpillar()
{
    if (!variable_global_exists("mp_inited") || !mp_on() || !mp_swaps_enabled())
    {
        draw_self();
        return;
    }
    var c = mp_sprite_char(sprite_index);
    if (c == 0)
    {
        draw_self();
        return;
    }
    if (!visible || image_alpha <= 0)
        return;
    // In a session everyone walks alone, as their own character: the game's party followers
    // aren't drawn (story cutscenes, which show the party as the story has it, still do).
}

// When a story cutscene starts (or ends), my figure turns into the story's (or back): the one I was
// fades out over the new one instead of changing in a single frame.
function mp_swap_fade_tick()
{
    var en = mp_swaps_enabled();
    if (en != global.mp_swap_prev && mp_on() && global.mp_cfg_char != 1 && !mp_in_battle_scene() && (global.mp_frame - global.mp_my_drawn) < 3 && sprite_exists(global.mp_my_spr))
    {
        global.mp_swap_fade = [global.mp_my_spr, global.mp_my_img, global.mp_my_x, global.mp_my_y, global.mp_my_xs, global.mp_my_ys, current_time];
        if (!en && !global.mp_swap_told)
        {
            global.mp_swap_told = 1;
            mp_notify("Story cutscenes show the party as the story has it.");
        }
    }
    global.mp_swap_prev = en;
}

function mp_swap_fade_draw()
{
    if (!variable_global_exists("mp_swap_fade") || !is_array(global.mp_swap_fade))
        return;
    var f = global.mp_swap_fade;
    var a = 1 - ((current_time - f[6]) / 400);
    if (a <= 0 || !sprite_exists(f[0]))
    {
        global.mp_swap_fade = -1;
        return;
    }
    draw_sprite_ext(f[0], f[1], f[2], f[3], f[4], f[5], 0, c_white, a);
}

// Sprite swaps apply outside shared story cutscenes and battles: walking around, talking to
// people, reading signs, doors, and anything that only happens in my own game. Shared
// cutscenes show the real party (their scripts move and animate it).
function mp_swaps_enabled()
{
    // (On the Chapter 3 board the party sits on the couch; the board pieces are swapped.)
    return global.mp_sstate != 1 && global.mp_sstate != 2 && !mp_in_battle_scene() && !mp_board_on();
}

// Returns the id of another connected player playing character c, or -1.
function mp_char_player_other(c)
{
    for (var i = 0; i < 8; i++)
    {
        if (i != global.mp_myid && global.mp_pconn[i] && global.mp_pchar[i] == c)
            return i;
    }
    return -1;
}

// Who the "go to" hotkey / menu entry takes me to: the host, or (for the host) the first other player.
function mp_goto_target()
{
    if (global.mp_role == 2)
        return 0;
    for (var i = 0; i < 8; i++)
    {
        if (i != global.mp_myid && global.mp_pconn[i])
            return i;
    }
    return -1;
}

// Moves me to where player pid is (unsticks a player from a puzzle or a broken room).
function mp_go_to_player(pid)
{
    var forced = false;
    if (!mp_on() || pid < 0 || pid == global.mp_myid || !global.mp_pconn[pid])
        return;
    if (global.mp_sstate != 0 || mp_in_battle_scene() || global.mp_warp_pending || global.mp_warp_delay > 0 || is_array(global.mp_pull) || !instance_exists(obj_mainchara) || mp_credits_running())
    {
        // Pressed again within 5 seconds: assume I am stuck and release the stuck state.
        if ((current_time - global.mp_goto_blocked) < 5000 && !mp_credits_running() && mp_unstick())
        {
            mp_notify("Released a stuck state.");
            global.mp_goto_blocked = -99999;
            forced = true;
        }
        else
        {
            global.mp_goto_blocked = current_time;
            mp_notify("Can't go there right now (press F8 again to force).");
            return;
        }
    }
    if (global.mp_proom[pid] < 0 || !room_exists(global.mp_proom[pid]))
        return;
    global.mp_warp_reenter = mp_dz_take((global.mp_pstate[pid] & 64) != 0 ? 1 : 0) || forced;
    global.mp_warp_mus = pid;
    if ((global.mp_pstate[pid] & 48) != 0)
        mp_warp(global.mp_proom[pid], -99999, 0, 0);
    else
        mp_warp(global.mp_proom[pid], global.mp_pix[pid], global.mp_piy[pid], 0);
    mp_log("going to " + global.mp_pname[pid]);
}

// Host: everyone comes to where I am (as if they all pressed F8).
function mp_bring_everyone()
{
    if (!mp_on() || global.mp_role != 1)
        return;
    if (mp_player_count() < 2)
    {
        mp_notify("Nobody else is here yet.");
        return;
    }
    if (global.mp_sstate != 0 || mp_in_battle_scene() || !instance_exists(obj_mainchara))
    {
        mp_notify("Can't bring everyone during a cutscene or battle.");
        return;
    }
    mp_send_pos(1, -1);
    mp_begin(61);
    mp_send();
    mp_log("bringing everyone here");
}

// Someone (the host) asked everyone to come over.
function mp_bring_recv(from)
{
    if (from < 0 || from >= 8 || from == global.mp_myid)
        return;
    mp_notify(global.mp_pname[from] + " is bringing everyone over.");
    // Busy (a fight, a cutscene): F8 later does the same.
    if (global.mp_sstate != 0 || mp_in_battle_scene() || global.mp_warp_pending || !instance_exists(obj_mainchara))
    {
        mp_notify("Busy right now: press F8 to go when you're done.");
        return;
    }
    mp_go_to_player(from);
}

// ---------------------------------------------------------------- positions

// 1 in the Dark World, 0 in the Light World (Chapter 1 and others may lack the variable).
function mp_dz()
{
    if (variable_global_exists("darkzone") && global.darkzone)
        return 1;
    return 0;
}

// Takes the sender's Light/Dark World state; true when that changes ours (the room must then
// be entered again so followers, sprites and room objects are made for the right world).
function mp_dz_take(dz)
{
    if (!variable_global_exists("darkzone") || mp_dz() == dz)
        return false;
    global.darkzone = dz;
    return true;
}

function mp_state_bits()
{
    var s = 0;
    if (mp_in_battle_scene())
        s |= 1;
    if (global.mp_sstate != 0)
        s |= 2;
    if (global.interact != 0)
        s |= 4;
    if (global.mp_ui_open)
        s |= 8;
    if (mp_board_on())
        s |= 16;
    if (mp_plat_on() || mp_climb_on())
        s |= 32;
    if (mp_dz())
        s |= 64;
    if ((s & 1) != 0 && mp_battle_ending())
        s |= 128;
    return s;
}

// My fight is ending: no enemy left (killed, spared or fled). Nobody joins it any more.
function mp_battle_ending()
{
    if (!variable_global_exists("monster"))
        return false;
    // (A fight still waiting for its first turn isn't ending: its enemies may not be counted yet,
    // global.monster still holding the last fight's zeros, as in the Sound of Justice's phase 2.)
    if (mp_battle_on() && global.mp_bwait && global.mp_bturn == 0)
        return false;
    for (var i = 0; i < 3; i++)
    {
        if (global.monster[i] != 0)
            return false;
    }
    return true;
}

function mp_send_pos(force, sock)
{
    var vis = 0;
    if (instance_exists(obj_mainchara) && (global.mp_frame - global.mp_my_drawn) < 3 && obj_mainchara.visible)
        vis = 1;
    var px = global.mp_my_x;
    var py = global.mp_my_y;
    var pspr = global.mp_my_spr;
    var pimg = global.mp_my_img;
    var pxs = global.mp_my_xs;
    var pys = global.mp_my_ys;
    // On the Chapter 3 board, my board piece is what the others see.
    var bi = mp_board_send_info();
    if (is_array(bi))
    {
        px = bi[0];
        py = bi[1];
        pspr = bi[2];
        pimg = bi[3];
        pxs = bi[4];
        pys = bi[5];
        vis = bi[6];
    }
    // In a Chapter 5 platforming section, my platformer figure.
    var plinfo = mp_plat_send_info();
    if (is_array(plinfo))
    {
        px = plinfo[0];
        py = plinfo[1];
        pspr = plinfo[2];
        pimg = plinfo[3];
        pxs = plinfo[4];
        pys = plinfo[5];
        vis = plinfo[6];
    }
    // Climbing a wall (Chapters 4-5), my climbing figure.
    var clinfo = mp_climb_send_info();
    if (is_array(clinfo))
    {
        px = clinfo[0];
        py = clinfo[1];
        pspr = clinfo[2];
        pimg = clinfo[3];
        pxs = clinfo[4];
        pys = clinfo[5];
        vis = clinfo[6];
    }
    var sig = string(room) + "," + string(round(px)) + "," + string(round(py)) + "," + string(pspr) + "," + string(pimg) + "," + string(vis) + "," + string(mp_state_bits());
    // Standing still: sent again every 1.5 s, but every 250 ms for the first 3 s in a room or after
    // someone joins (a lost first position would leave me missing from their screen until the next one).
    var still_every = (global.mp_room_frames < 90 || current_time < global.mp_pos_fast_until) ? 250 : 1500;
    if (!force && sig == global.mp_pos_last && (current_time - global.mp_pos_time) < still_every)
        return;
    global.mp_pos_last = sig;
    global.mp_pos_time = current_time;
    mp_begin(10);
    mp_wu16(room);
    mp_ws16(px);
    mp_ws16(py);
    mp_ws16(pspr);
    mp_wu8(pimg);
    mp_ws8(pxs * 10);
    mp_ws8(pys * 10);
    mp_wu8(vis);
    mp_wu8(mp_state_bits());
    // The character's own position (px/py above are where its sprite is drawn).
    var ix = 0;
    var iy = 0;
    if (instance_exists(obj_mainchara))
    {
        ix = obj_mainchara.x;
        iy = obj_mainchara.y;
    }
    mp_ws16(ix);
    mp_ws16(iy);
    // (No followers any more: always 0, kept so build 19 games still read the message.)
    mp_wu8(0);
    if (is_struct(sock))
        mp_send_unreliable_to(sock);
    else
        mp_send();
}

function mp_recv_pos(pid, b)
{
    if (pid == global.mp_myid)
        return;
    var oldroom = global.mp_proom[pid];
    global.mp_proom[pid] = buffer_read(b, buffer_u16);
    global.mp_px[pid] = buffer_read(b, buffer_s16);
    global.mp_py[pid] = buffer_read(b, buffer_s16);
    global.mp_pspr[pid] = buffer_read(b, buffer_s16);
    global.mp_pimg[pid] = buffer_read(b, buffer_u8);
    global.mp_pxs[pid] = buffer_read(b, buffer_s8) / 10;
    global.mp_pys[pid] = buffer_read(b, buffer_s8) / 10;
    global.mp_pvis[pid] = buffer_read(b, buffer_u8);
    global.mp_pstate[pid] = buffer_read(b, buffer_u8);
    global.mp_pix[pid] = buffer_read(b, buffer_s16);
    global.mp_piy[pid] = buffer_read(b, buffer_s16);
    // (A build 19 host still sends the NPC followers it draws: read past them.)
    var nf = buffer_read(b, buffer_u8);
    for (var f = 0; f < nf; f++)
    {
        buffer_read(b, buffer_u8);
        buffer_read(b, buffer_s16);
        buffer_read(b, buffer_u8);
        buffer_read(b, buffer_s16);
        buffer_read(b, buffer_s16);
        buffer_read(b, buffer_s8);
        buffer_read(b, buffer_s8);
    }
    global.mp_ppostime[pid] = current_time;
    if (oldroom != global.mp_proom[pid])
    {
        global.mp_proom_t[pid] = current_time;
        var g = global.mp_pghost[pid];
        if (instance_exists(g) && !g.leaving)
            g.snap = 1;
    }
    // (A freshly joined client goes to the host: mp_join_warp_tick, every frame until it's done.)
}

// The opening (Chapter 1's vessel creation: the DEVICE_* objects in the PLACE_* rooms) belongs to
// the host, like the rest of the story: a client doesn't make a vessel of its own.
// - The host is past it (in the game): skip it, the file is named after me, and go to the host.
// - The host isn't (still in its own opening, the title or the file select): wait on a "the host is
//   creating the vessel" screen, the opening paused, until the host is in the game.
// (The vessel screens can't be mirrored: they are drawn text and shapes, not sprites.)
function mp_opening_objs()
{
    return ["DEVICE_CONTACT", "DEVICE_CHOICE", "DEVICE_GONERMAKER", "DEVICE_APPEARANCE", "DEVICE_FAILURE", "DEVICE_OBACK_4", "obj_writer"];
}

function mp_opening_hold(on)
{
    if (on == global.mp_open_held && !on)
        return;
    var names = mp_opening_objs();
    for (var i = 0; i < array_length(names); i++)
    {
        var o = asset_get_index(names[i]);
        if (o < 0)
            continue;
        if (on)
            instance_deactivate_object(o);
        else
            instance_activate_object(o);
    }
    if (on && !global.mp_open_held)
        mp_log("opening: the host isn't in the game yet, waiting");
    global.mp_open_held = on;
}

function mp_opening_tick()
{
    global.mp_open_wait = 0;
    // (PLACE_FAILURE is a PLACE_ room too, but it is the Game Over's choice, not the opening.)
    var inopen = string_pos("PLACE_", room_get_name(room)) == 1 && !mp_gameover_room();
    if (!inopen || global.mp_role != 2 || global.mp_linkstate != 3 || !global.mp_pconn[0])
    {
        if (global.mp_open_held)
        {
            if (inopen)
                mp_log("opening: no host any more, going on alone");
            mp_opening_hold(false);
        }
        return;
    }
    var hr = global.mp_proom[0];
    var past = hr >= 0 && mp_room_ok(hr) && !mp_room_title(hr);
    if (!past)
    {
        global.mp_open_wait = 1;
        mp_opening_hold(true);
        return;
    }
    if (!global.mp_need_warp || global.mp_warp_pending || global.mp_warp_delay > 0)
        return; // the host's state (asked for when the new file started) hasn't arrived yet
    global.mp_need_warp = 0;
    var nm = global.mp_pname[global.mp_myid];
    if (is_string(nm) && nm != "")
        global.truename = string_copy(string_upper(nm), 1, 12);
    global.flag[6] = 0;
    snd_free_all();
    window_set_caption("DELTARUNE"); // (the opening had set it to "CONTACT")
    mp_log("opening: the host is past it, skipping to " + room_get_name(hr) + " as " + string(global.truename));
    global.mp_open_held = 0;
    global.mp_warp_reenter = 0;
    global.mp_warp_mus = 0;
    if ((global.mp_pstate[0] & 48) != 0)
        mp_warp(hr, -99999, 0, 0);
    else
        mp_warp(hr, global.mp_pix[0], global.mp_piy[0], 0);
}

// A client that just joined (or loaded a save, which fetches the host's state again) goes to the
// host, whatever it is doing. It used to be one attempt when the host's first position arrived,
// skipped for good if the client was busy at that moment (talking, a cutscene of its own, the
// file select), which left players stranded. Now it keeps trying every frame until it has gone:
// - in my own conversation, cutscene or a stuck sync state: all of it is dropped, then I go;
// - no character to move yet (title screen, file select, a room change): wait, then go at once;
// - in a battle: wait for it to end (a fight can't be left halfway);
// - already watching the host's cutscene, or the host is pulling me somewhere: that's being with
//   the host, nothing more to do.
function mp_join_warp_tick()
{
    if (!global.mp_need_warp)
        return;
    if (global.mp_role != 2 || global.mp_linkstate != 3)
    {
        if (global.mp_role != 2)
            global.mp_need_warp = 0;
        return;
    }
    if (!global.mp_pconn[0] || global.mp_proom[0] < 0 || !mp_room_ok(global.mp_proom[0]))
        return; // the host's position hasn't arrived yet (it's resent at least every 1.5 s)
    if (mp_room_title(global.mp_proom[0]))
        return; // the host is on the title screen / file select: go when it's in the game
    if ((global.mp_sstate != 0 && global.mp_slead == 0) || (is_array(global.mp_pull) && global.mp_pull[1] == 0))
    {
        mp_log("join: already following the host");
        global.mp_need_warp = 0;
        return;
    }
    if ((global.mp_pstate[0] & 2) != 0)
        return; // the host is in a cutscene: its pull brings me in
    var dropped = false;
    if (global.mp_warp_pending || global.mp_warp_delay > 0 || mp_credits_running() || mp_in_battle_scene() || instance_exists(obj_battlecontroller))
        return;
    if (global.mp_sstate != 0 || is_array(global.mp_pull) || global.interact != 0)
    {
        mp_log("join: dropping what I was doing to go to the host (sstate " + string(global.mp_sstate) + ", interact " + string(global.interact) + ")");
        // (A scene of mine that was cut short may have been the room's own controller, which also
        // runs its switches and force fields: the room is entered again, built from the shared
        // story, even when I'm already next to the host.)
        var was_killed = global.mp_scenes_killed;
        global.mp_scenes_killed = 0;
        mp_unstick();
        dropped = global.mp_scenes_killed;
        global.mp_scenes_killed = was_killed || dropped;
    }
    if (!instance_exists(obj_mainchara))
        return;
    global.mp_need_warp = 0;
    var rm = global.mp_proom[0];
    if (room == rm && !dropped && point_distance(obj_mainchara.x, obj_mainchara.y, global.mp_pix[0], global.mp_piy[0]) < 60)
    {
        mp_log("join: already next to the host");
        return;
    }
    mp_log("join: going to the host in " + room_get_name(rm));
    global.mp_warp_reenter = mp_dz_take((global.mp_pstate[0] & 64) != 0 ? 1 : 0) || (dropped && room == rm);
    global.mp_warp_mus = 0;
    // (On the Chapter 3 board the host's position is its board piece's: just go to the room
    // and sit down where the game puts us.)
    if ((global.mp_pstate[0] & 48) != 0)
        mp_warp(rm, -99999, 0, 0);
    else
        mp_warp(rm, global.mp_pix[0], global.mp_piy[0], 0);
}

// ---------------------------------------------------------------- ghosts

function mp_ghost_remove(pid)
{
    var g = global.mp_pghost[pid];
    if (instance_exists(g))
    {
        with (g)
            instance_destroy();
    }
    global.mp_pghost[pid] = -4;
}

function mp_ghosts_clear()
{
    with (obj_mp_ghost)
        instance_destroy();
    for (var i = 0; i < 8; i++)
        global.mp_pghost[i] = -4;
}

// Open-world battles: a friend in a fight stays where they were, so others can walk up and join.
function mp_ghost_fighting(i)
{
    return global.mp_open && (global.mp_pstate[i] & 1) != 0;
}

// Creates / removes the ghost instances that show other players walking around.
function mp_ghosts_update()
{
    var plat = mp_plat_on() || mp_climb_on();
    var showall = global.mp_sstate == 0 && !mp_in_battle_scene() && (instance_exists(obj_mainchara) || plat);
    var board = mp_board_on();
    for (var i = 0; i < 8; i++)
    {
        var want = showall && i != global.mp_myid && global.mp_pconn[i] && global.mp_proom[i] == room && (global.mp_pvis[i] || mp_ghost_fighting(i)) && (global.mp_pstate[i] & 2) == 0 && ((global.mp_pstate[i] & 1) == 0 || mp_ghost_fighting(i)) && sprite_exists(global.mp_pspr[i]);
        // Board pieces only show on the board, and only on the board screen I'm looking at.
        if (want && (((global.mp_pstate[i] & 16) != 0) != board))
            want = false;
        if (want && board && !is_array(mp_board_ghost_xy(i)))
            want = false;
        // Platformer figures only show in platforming sections, and the walking party only outside them.
        if (want && (((global.mp_pstate[i] & 32) != 0) != plat))
            want = false;
        var g = global.mp_pghost[i];
        if (want && instance_exists(g) && g.leaving)
        {
            // Back before it faded out: a new one fades in where they are now.
            with (g)
                instance_destroy();
            g = -4;
        }
        if (want && !instance_exists(g))
        {
            g = instance_create_depth(global.mp_px[i], global.mp_py[i], 0, obj_mp_ghost);
            g.pid = i;
            global.mp_pghost[i] = g;
        }
        else if (!want && instance_exists(g) && !g.leaving)
        {
            // Gone through a door: fades out where they were last seen (else just goes).
            if (global.mp_pconn[i] && global.mp_proom[i] != room && showall)
                g.leaving = 1;
            else
                mp_ghost_remove(i);
        }
    }
}

// ---------------------------------------------------------------- per-frame world logic

function mp_world_tick()
{
    mp_entry_tick();
    mp_join_tick();
    mp_opening_tick();
    mp_join_warp_tick();
    if (global.mp_battle_pulled && !mp_in_battle_scene())
        mp_kill_scenes();
    if (global.mp_warp_delay > 0)
    {
        global.mp_warp_delay -= 1;
        // Going into a fight: stand still until it starts. The room's start spot (or the leader's)
        // may be on a door, which would take me out of the room first (Chapter 5 garden).
        if (global.mp_warp_action == 1 && global.interact == 0)
            global.interact = 1;
        if (global.mp_warp_delay == 0)
            mp_warp_place();
    }
    if ((global.mp_frame mod 3) == 0 || global.mp_pos_force)
    {
        mp_send_pos(global.mp_pos_force, -1);
        global.mp_pos_force = 0;
    }
    if (global.interact == 0 && button1_p() && instance_exists(obj_mainchara))
        global.mp_lastz = global.mp_frame;
    mp_vars_tick();
    mp_postbattle_tick();
    if (global.mp_goto_timer > 0)
    {
        global.mp_goto_timer -= 1;
        if (global.mp_goto_timer == 0)
        {
            // After a Game Over: only once the host has reloaded too (not still on the Game Over
            // screen or the file select, nor in a fight or cutscene). Up to 2 minutes.
            var hr = global.mp_proom[0];
            var host_ready = global.mp_pconn[0] && hr >= 0 && room_exists(hr) && mp_room_ok(hr) && (global.mp_pstate[0] & 3) == 0;
            if (!host_ready && global.mp_goto_waits < 120)
            {
                global.mp_goto_waits += 1;
                global.mp_goto_timer = 30;
            }
            else
            {
                global.mp_goto_waits = 0;
                if (host_ready)
                    mp_go_to_player(0);
            }
        }
    }
    mp_room_refresh_tick();
    mp_rooms_together_tick();
    mp_music_tick();
    if ((global.mp_frame mod 30) == 0)
        mp_puz_forget_tick();
    mp_puz_tiles_tick();
    mp_puz_sw_tick();
    mp_plat_followers_tick();
    mp_ripple_tick();
}

// ---------------------------------------------------------------- rooms together

// Unless the host turned on "Separate rooms" (Experimental), everyone changes rooms together:
// whoever goes through a door brings the others with them, to the spot they came in at. Inside a
// room everyone walks on their own. (Cutscenes and battles bring everyone in their own way.)
function mp_rooms_together_tick()
{
    if (!mp_on())
        return;
    if (global.mp_room_walked)
    {
        // Wait until the game has put me at the door's spot (and stop waiting in rooms without a
        // player, like shops).
        if (global.mp_room_frames > 90 || global.mp_sstate != 0 || mp_in_battle_scene())
            global.mp_room_walked = 0;
        else if (global.mp_room_frames >= 4 && instance_exists(obj_mainchara) && !global.mp_warp_pending && global.mp_warp_delay == 0)
        {
            global.mp_room_walked = 0;
            if (!global.mp_seprooms && !global.mp_need_warp && mp_player_count() >= 2)
            {
                global.mp_room_own_t = current_time;
                global.mp_follow = -1;
                mp_begin(92);
                mp_wu16(room);
                mp_ws16(obj_mainchara.x);
                mp_ws16(obj_mainchara.y);
                mp_wu8(mp_state_bits());
                mp_send();
                mp_log("rooms together: I went to " + room_get_name(room));
            }
        }
    }
    if (!is_array(global.mp_follow))
        return;
    var f = global.mp_follow;
    if (global.mp_seprooms || f[1] == room || !global.mp_pconn[f[0]])
    {
        global.mp_follow = -1;
        return;
    }
    // Free to go: not in a cutscene, a fight, a warp, a menu of the game or being pulled somewhere.
    if (global.mp_sstate != 0 || mp_in_battle_scene() || global.mp_warp_pending || global.mp_warp_delay > 0 || is_array(global.mp_pull)
        || !instance_exists(obj_mainchara) || mp_credits_running() || global.interact != 0)
        return;
    global.mp_follow = -1;
    mp_log("rooms together: following " + global.mp_pname[f[0]] + " to " + room_get_name(f[1]));
    global.mp_warp_reenter = mp_dz_take((f[4] & 64) != 0 ? 1 : 0);
    global.mp_warp_mus = f[0];
    if ((f[4] & 48) != 0)
        mp_warp(f[1], -99999, 0, 0);
    else
        mp_warp(f[1], f[2], f[3], 0);
}

// Another player walked into a room (type 92).
function mp_rooms_together_recv(from, b)
{
    var rm = buffer_read(b, buffer_u16);
    var xx = buffer_read(b, buffer_s16);
    var yy = buffer_read(b, buffer_s16);
    var st = buffer_read(b, buffer_u8);
    if (from < 0 || from >= 8 || from == global.mp_myid || global.mp_seprooms || !room_exists(rm) || !mp_room_ok(rm))
        return;
    // Two players took doors at the same moment: the lower number (the host first) leads.
    if (current_time - global.mp_room_own_t < 2000 && global.mp_myid < from)
        return;
    if (rm == room && !global.mp_warp_pending)
    {
        global.mp_follow = -1;
        return;
    }
    global.mp_follow = [from, rm, xx, yy, st];
}

// Moves the local player to (rm, xx, yy). action: 0 none, 1 start pulled battle.
function mp_warp(rm, xx, yy, action)
{
    mp_log("warp to " + room_get_name(rm) + " " + string(xx) + "," + string(yy) + " action=" + string(action) + " from " + room_get_name(room));
    global.mp_warp_x = xx;
    global.mp_warp_y = yy;
    global.mp_warp_action = action;
    var reenter = global.mp_warp_reenter;
    global.mp_warp_reenter = 0;
    if ((room != rm || reenter) && room_exists(rm))
    {
        global.mp_warp_pending = 1;
        global.mp_warp_room = rm;
        global.interact = 3;
        // We place the player ourselves (mp_warp_place). A door's entrance number left over
        // from the last room would make obj_mainchara look for that room's entry marker,
        // which the target room may not have (Chapter 1 crashes on a missing obj_markerC).
        global.entrance = 0;
        if (room == rm)
            room_restart();
        else
            room_goto(rm);
    }
    else
    {
        global.mp_warp_pending = 0;
        mp_warp_place();
    }
}

function mp_warp_place()
{
    // x = -99999: change room only, keep the position the game gave us.
    if (global.mp_warp_x == -99999)
    {
        var act0 = global.mp_warp_action;
        global.mp_warp_action = 0;
        if (global.interact == 3)
            global.interact = 0;
        mp_music_follow(global.mp_warp_mus);
        global.mp_warp_mus = -1;
        if (act0 == 2)
            mp_sync_arrived();
        return;
    }
    with (obj_mainchara)
    {
        x = global.mp_warp_x;
        y = global.mp_warp_y;
    }
    // (On the Chapter 3 board the party sits still on the couch.)
    with (obj_caterpillarchara)
    {
        if (instance_exists(obj_mainchara) && !mp_board_on())
        {
            x = obj_mainchara.x;
            y = obj_mainchara.y;
            scr_caterpillar_interpolate();
        }
    }
    mp_music_follow(global.mp_warp_mus);
    global.mp_warp_mus = -1;
    global.mp_fade = 1;
    var act = global.mp_warp_action;
    global.mp_warp_action = 0;
    if (global.interact == 3)
        global.interact = 0;
    if (act == 1)
    {
        mp_kill_scenes();
        mp_battle_force_start();
    }
    if (act == 2)
        mp_sync_arrived();
}

// Did a friend's game turn this bit of story flag fl on (and is it still on)? Only those count:
// several things can share one bit (a room's leaf piles), and my own take only removes what I took.
function mp_friend_set_bit(fl, bit)
{
    if (!variable_global_exists("mp_rflagbits") || ((real(global.flag[fl]) >> bit) & 1) == 0)
        return false;
    var k = string(fl);
    return variable_struct_exists(global.mp_rflagbits, k) && ((variable_struct_get(global.mp_rflagbits, k) >> bit) & 1) == 1;
}

// A force field that goes when a story flag is 1 (`disableflag`, Chapters 2 and 5: mushroom rooms,
// pressure plates, the musical door) only checks it when built, so a friend's solve left mine up.
// Now, when a friend's game turned that flag on, mine goes (as the room has it when built). Only a
// friend's flag: my own solve is left to the room's own code (it may fade the field in a scene).
// Prepended to obj_forcefield's Step.
function mp_forcefield_follow()
{
    if (disableflag <= 0 || !variable_global_exists("mp_inited") || !mp_on())
        return;
    if (global.flag[disableflag] != 1 || !mp_friend_set_bit(disableflag, 0))
        return;
    mp_log("force field flag" + string(disableflag) + " turned on by a friend: gone here too");
    instance_destroy();
    exit;
}

// A chest a friend opened: its item flag is shared, so mine already says "(The chest is empty.)",
// but it still looked closed until I came back to the room. Now it shows open as soon as the flag
// is there (the look the room gives it when built). Prepended to obj_treasure_room's Begin Step.
function mp_chest_follow()
{
    if (!variable_global_exists("mp_inited") || !mp_on() || image_index != 0 || myinteract != 0)
        return;
    if (!is_real(itemflag) || itemflag <= 0 || global.flag[itemflag] != 1)
        return;
    image_index = 1;
    mp_log("chest flag" + string(itemflag) + " opened by a friend: shown open here too");
}

// Joining someone's battle: the room's own story scene (which may be what started their
// battle) must not start here too - it would play its dialogue over the battle, and start a
// second battle inside it. Their scene is the one that counts; we get its results via shared state.
// Every cutscene in the game is an object that calls scr_cutscene_make() and keeps the result in
// its own `cutscene_master` variable, so (whatever the object is called, in any chapter) any
// object with a cutscene master, and the masters themselves, go. Objects that haven't started yet
// are caught on the frame they start (this runs every frame until the battle exists); chapter 2
// style `obj_*scene*` / chapter 1 style `obj_*event` controllers are removed up front.
// With keep_rooms (a scene stopped after it was watched, no room rebuild follows): a room's own
// controller (`obj_room_*`, which also runs the room's switches and force fields) loses only its
// cutscene master and carries on (it waits for the master to be gone, then gives control back).
function mp_kill_scenes(keep_rooms = false)
{
    if (mp_test_has("nokill"))
        return;
    with (all)
    {
        var nm = object_get_name(object_index);
        if (variable_instance_exists(id, "cutscene_master"))
        {
            var m = cutscene_master;
            if (m != noone && instance_exists(m))
            {
                with (m)
                    instance_destroy();
            }
            if (string_pos("obj_mp_", nm) != 1 && !(keep_rooms && string_pos("obj_room_", nm) == 1))
            {
                global.mp_scenes_killed = 1;
                instance_destroy();
            }
        }
        else if (string_pos("obj_", nm) == 1 && (string_pos("scene", nm) > 0 || string_pos("event", nm) > 0) && string_pos("obj_mp_", nm) != 1)
        {
            global.mp_scenes_killed = 1;
            instance_destroy();
        }
    }
    var cm = asset_get_index("obj_cutscene_master");
    if (cm >= 0)
    {
        with (cm)
            instance_destroy();
    }
}

// After a battle I was pulled into with my own cutscene cut short (mp_kill_scenes): the scene
// may have left my character hidden, the party replaced by markers and interact stuck. Once the
// others' story changes have arrived, put the character back and enter the room again at the same
// spot so it is built from the shared story state.
function mp_postbattle_tick()
{
    if (global.mp_postbattle <= 0)
        return;
    global.mp_postbattle -= 1;
    if (global.mp_postbattle > 0)
        return;
    if (mp_in_battle_scene() || global.mp_sstate != 0 || global.mp_warp_pending || global.mp_warp_delay > 0 || is_array(global.mp_pull) || !instance_exists(obj_mainchara) || mp_credits_running())
    {
        global.mp_postbattle = 30; // not yet
        return;
    }
    // A story event of this room that survived the battle carries on after it: let it finish
    // (it is the one that moves the story on); only if it stays stuck is the room rebuilt.
    if (mp_room_event_active() && global.mp_postbattle_waits < 20)
    {
        global.mp_postbattle_waits += 1;
        global.mp_postbattle = 30;
        return;
    }
    global.mp_postbattle_waits = 0;
    mp_vars_apply_queue();
    with (obj_mainchara)
        visible = 1;
    if (global.interact != 0 && !instance_exists(obj_writer) && !instance_exists(obj_dialoguer) && !mp_cutscene_running())
        global.interact = 0;
    mp_log("rebuilding the room after a battle that cut my scene short");
    global.mp_warp_reenter = 1;
    mp_warp(room, obj_mainchara.x, obj_mainchara.y, 0);
}

// Frees a stuck sync state (a cutscene or battle join that never finished): used by F8 when
// pressed twice. Never while a battle is actually on screen.
function mp_unstick()
{
    if (instance_exists(obj_battlecontroller))
        return false;
    mp_close_local_dialogue();
    global.mp_sstate = 0;
    global.mp_slead = -1;
    global.mp_pull = -1;
    global.mp_classify = 0;
    global.mp_battle_pulled = 0;
    global.mp_warp_pending = 0;
    global.mp_warp_delay = 0;
    global.mp_postbattle = 0;
    mp_kill_scenes();
    if (instance_exists(obj_mainchara))
    {
        with (obj_mainchara)
            visible = 1;
    }
    if (global.interact != 0)
        global.interact = 0;
    return true;
}

// obj_mp_controller Room Start.
function mp_room_start()
{
    if (!variable_global_exists("mp_inited"))
        return;
    mp_ghosts_clear();
    global.mp_pos_force = 1;
    global.mp_room_frames = 0;
    global.mp_room_calm = 0;
    global.mp_room_plot = variable_global_exists("plot") ? global.plot : 0;
    // Pulled into a story fight: the fight's party again, if the room's own Create changed it.
    if (variable_global_exists("mp_pull_party") && is_array(global.mp_pull_party))
    {
        var pp = global.mp_pull_party;
        global.mp_pull_party = -1;
        if (global.char[0] != pp[0] || global.char[1] != pp[1] || global.char[2] != pp[2])
        {
            mp_log("room start: the fight's party " + string(pp[0]) + string(pp[1]) + string(pp[2]) + " again (the room set " + string(global.char[0]) + string(global.char[1]) + string(global.char[2]) + ")");
            var vc = mp_var_index("char");
            for (var i = 0; i < 3; i++)
                mp_var_apply(vc, i, pp[i]);
        }
    }
    mp_checkpoint_take();
    mp_enemy_gone_room_start();
    // The mod's warp keeps interact at 3 for a few frames; objects that read variables the
    // player object only sets while interact is 0 (Chapter 1's Ralsei run event reads runmove) would crash.
    with (obj_mainchara)
    {
        if (!variable_instance_exists(id, "runmove"))
            runmove = 0;
    }
    if (string_pos("room_gameover", room_get_name(room)) == 1)
        global.mp_gameover = 1;
    // Mirroring a cutscene: this room's own objects must not run (its copy of the scene).
    if (global.mp_sstate == 5)
        mp_mirror_freeze();
    // Rooms together: did I walk in here myself (a door)? Told to the others once I stand here.
    global.mp_room_walked = !global.mp_warp_pending && global.mp_sstate == 0 && !mp_in_battle_scene()
        && room != global.mp_room_prev && mp_room_ok(room) && !mp_room_title(room);
    global.mp_room_prev = room;
    if (global.mp_warp_pending)
    {
        if (room == global.mp_warp_room)
        {
            // Wait a few frames before stepping onto the spot, like arriving through a door:
            // new party followers only get their sprites in their first Step, and a cutscene
            // starting on the very first frame would copy empty sprites into its actors.
            global.mp_warp_pending = 0;
            global.mp_warp_delay = 4;
        }
    }
}

// ---------------------------------------------------------------- shared story state

// The room's own objects (Lancer standing at the gate, doors, NPCs) are made from the story
// progress at the moment the room is entered. When another player moves the story on while
// I stand in free roam, my room is out of date: once the changes have settled, enter it again
// (same spot) so it is built like theirs.
function mp_room_refresh_tick()
{
    if (global.mp_plot_remote < 0)
        return;
    // (Only when the story moved on: taking a lower plot, e.g. when joining a host who is behind, must not rebuild the room.)
    if (!variable_global_exists("plot") || global.plot <= global.mp_room_plot)
    {
        global.mp_plot_remote = -1;
        return;
    }
    if (global.mp_frame - global.mp_plot_remote < 90)
        return;
    if (global.interact != 0 || global.mp_sstate != 0 || mp_in_battle_scene() || global.mp_warp_pending || global.mp_warp_delay > 0 || is_array(global.mp_pull))
        return;
    if (mp_room_event_active() || mp_credits_running() || mp_board_on() || mp_plat_on() || mp_climb_on() || !instance_exists(obj_mainchara))
        return;
    global.mp_plot_remote = -1;
    mp_log("room refresh: plot " + string(global.mp_room_plot) + " -> " + string(global.plot));
    global.mp_warp_reenter = 1;
    mp_warp(room, obj_mainchara.x, obj_mainchara.y, 0);
}

// Variables that make up the shared save state. len 0 = scalar.
function mp_vars_init()
{
    global.mp_vname = ["plot", "gold", "xp", "lv", "lgold", "lxp", "llv", "lweapon", "larmor", "lhp", "lmaxhp", "lat", "ldf", "flag", "item", "keyitem", "weapon", "armor", "litem", "phone", "char", "hp", "maxhp", "at", "df", "mag", "guts", "charweapon", "chararmor1", "chararmor2"];
    global.mp_vcount = array_length(global.mp_vname);
    global.mp_vlen = array_create(global.mp_vcount, 0);
    global.mp_vshadow = array_create(global.mp_vcount, 0);
    mp_inv_init();
    global.mp_vqueue = ds_list_create();
    global.mp_vscan = 0;
    global.mp_vscan_flag = 60;
    global.mp_loaded = 0;
}

function mp_var_index(nm)
{
    for (var v = 0; v < global.mp_vcount; v++)
    {
        if (global.mp_vname[v] == nm)
            return v;
    }
    return -1;
}

function mp_vars_valid(v)
{
    var nm = global.mp_vname[v];
    if (!variable_global_exists(nm))
        return false;
    var val = variable_global_get(nm);
    if (global.mp_vlen[v] > 0)
        return is_array(val);
    return !is_array(val);
}

function mp_vars_reset_shadow()
{
    // (Money and the bag start over from what I have now too: mp_inv_tick.)
    if (variable_global_exists("mp_inv_needreset"))
        global.mp_inv_needreset = true;
    ds_list_clear(global.mp_vqueue);
    for (var v = 0; v < global.mp_vcount; v++)
    {
        global.mp_vlen[v] = 0;
        if (!variable_global_exists(global.mp_vname[v]))
            continue;
        var val = variable_global_get(global.mp_vname[v]);
        if (is_array(val))
        {
            global.mp_vlen[v] = array_length(val);
            var sh = array_create(global.mp_vlen[v], 0);
            array_copy(sh, 0, val, 0, global.mp_vlen[v]);
            global.mp_vshadow[v] = sh;
        }
        else
        {
            global.mp_vshadow[v] = val;
        }
    }
}

// Nothing is sent while a possible cutscene is being classified either: its first flag or
// plot changes would otherwise reach the others before the pull and stop the cutscene from
// triggering in their games.
function mp_vars_can_sync()
{
    return global.mp_sstate == 0 && global.mp_classify == 0 && !mp_in_battle_scene() && !global.mp_party_local;
}

// Story flags below 60 are settings / transient battle state and stay local.
function mp_var_local_only(v, i)
{
    return global.mp_vname[v] == "flag" && i < 60;
}

// The connection of player pid (host side), or undefined.
function mp_peer_of_pid(pid)
{
    var k = ds_map_find_first(global.mp_peers);
    while (!is_undefined(k))
    {
        var p = ds_map_find_value(global.mp_peers, k);
        if (is_struct(p) && variable_struct_exists(p, "pid") && p.pid == pid)
            return p;
        k = ds_map_find_next(global.mp_peers, k);
    }
    return undefined;
}

// Prepended to scr_gamestart: a new file (or the reset before a load) wipes the story state.
// Like loading a save, it must not be broadcast: a client fetches the host's state instead.
function mp_on_game_reset()
{
    if (!variable_global_exists("mp_inited"))
        return;
    global.mp_loaded = 1;
}

// Prepended to scr_load: a save was just loaded.
function mp_on_save_loaded()
{
    if (!variable_global_exists("mp_inited"))
        return;
    global.mp_loaded = 1;
    // A pending post-battle room rebuild belongs to the room we just left. Left running through a
    // Game Over it fires in the loaded room on only some players' games and restarts its story there.
    global.mp_scenes_killed = 0;
    global.mp_postbattle = 0;
    global.mp_postbattle_waits = 0;
    // Continue after a Game Over: everyone reloads their own save, so meet at the host afterwards.
    if (global.mp_gameover && mp_on() && global.mp_role == 2)
        global.mp_goto_timer = 180;
    global.mp_gameover = 0;
}

function mp_vars_tick()
{
    if (global.mp_loaded)
    {
        // Don't broadcast the differences a save file introduced. The host's world is the
        // shared one: clients ask for it again, a host pushes its own to everyone.
        global.mp_loaded = 0;
        mp_vars_reset_shadow();
        if (global.mp_role == 1)
        {
            mp_vars_send_full(-1);
        }
        else
        {
            mp_begin(21);
            mp_send();
        }
        return;
    }
    if (!mp_vars_can_sync())
        return;
    // Apply changes that arrived while we were busy.
    mp_vars_apply_queue();
    mp_items_apply();
    mp_inv_tick();
    mp_digest_tick();
    if ((global.mp_frame mod 2) != 0)
        return;
    mp_vars_send_changes(false);
}

// ---------------------------------------------------------------- drift check
//
// Every 5 s the host sends a short fingerprint of the shared state, one per variable (message 67).
// A client in free roam compares it with its own; the names that differ are logged ([MPDRIFT]),
// and a difference still there three times in a row (about 15 s: longer than any change takes to
// travel) gets the host's whole state back (message 68, at most once a minute), where the player is.

function mp_vars_digest()
{
    var s = "";
    for (var v = 0; v < global.mp_vcount; v++)
    {
        if (!mp_vars_valid(v))
        {
            s += "------";
            continue;
        }
        var val = variable_global_get(global.mp_vname[v]);
        var t = "";
        if (is_array(val))
        {
            var isflag = global.mp_vname[v] == "flag";
            var n = array_length(val);
            for (var i = 0; i < n; i++)
            {
                if (isflag && i < 60)
                    continue;
                t += string(val[i]) + ",";
            }
        }
        else
        {
            t = string(val);
        }
        s += string_copy(md5_string_utf8(t), 1, 6);
    }
    return s;
}

function mp_digest_tick()
{
    if (!variable_global_exists("mp_dg_t"))
    {
        global.mp_dg_t = current_time;
        global.mp_dg_strikes = 0;
        global.mp_dg_repair_t = -100000;
        global.mp_dg_last = "";
    }
    if (global.mp_role != 1 || mp_player_count() < 2 || (current_time - global.mp_dg_t) < 5000)
        return;
    if (ds_list_size(global.mp_vqueue) > 0)
        return;
    global.mp_dg_t = current_time;
    mp_begin(67);
    mp_wstr(mp_vars_digest());
    mp_send();
}

function mp_digest_recv(from, type, b, p)
{
    if (type == 68)
    {
        if (global.mp_role == 1 && is_struct(p))
        {
            mp_log("drift: sending " + global.mp_pname[from] + " the whole state");
            mp_vars_send_full(p, true);
        }
        return;
    }
    var hs = buffer_read(b, buffer_string);
    if (from != 0 || global.mp_role != 2 || !variable_global_exists("mp_dg_t"))
        return;
    if (!mp_vars_can_sync() || ds_list_size(global.mp_vqueue) > 0 || global.mp_sstate != 0)
        return;
    var mine = mp_vars_digest();
    var diff = "";
    for (var v = 0; v < global.mp_vcount; v++)
    {
        if (string_copy(hs, (v * 6) + 1, 6) != string_copy(mine, (v * 6) + 1, 6))
            diff += (diff == "" ? "" : ",") + global.mp_vname[v];
    }
    if (diff == "")
    {
        global.mp_dg_strikes = 0;
        global.mp_dg_last = "";
        return;
    }
    global.mp_dg_strikes = (diff == global.mp_dg_last) ? global.mp_dg_strikes + 1 : 1;
    global.mp_dg_last = diff;
    mp_log("[MPDRIFT] differs from the host's: " + diff + " (" + string(global.mp_dg_strikes) + ")");
    if (global.mp_dg_strikes >= 3 && (current_time - global.mp_dg_repair_t) > 60000)
    {
        global.mp_dg_repair_t = current_time;
        global.mp_dg_strikes = 0;
        mp_begin(68);
        mp_send();
    }
}

// Sends what changed in the shared state since last time. Normally spread over frames
// (the big flag array in slices, at most one message); full = everything right now.
function mp_vars_send_changes(full)
{
    var started = false;
    var counters = []; // (sent after the flag message: mp_begin would wipe the one being built)
    for (var v = 0; v < global.mp_vcount; v++)
    {
        if (!mp_vars_valid(v))
            continue;
        var nm = global.mp_vname[v];
        // Money and the bag go out as changes instead (scr_mp_inv).
        if (mp_inv_owns(nm))
            continue;
        var val = variable_global_get(nm);
        if (global.mp_vlen[v] > 0)
        {
            var sh = global.mp_vshadow[v];
            var a = 0;
            var z = min(global.mp_vlen[v], array_length(val));
            if (nm == "flag" && !full)
            {
                // Spread the big flag array over several frames.
                a = global.mp_vscan_flag;
                z = min(z, a + 1500);
                global.mp_vscan_flag = z;
                if (global.mp_vscan_flag >= min(global.mp_vlen[v], array_length(val)))
                    global.mp_vscan_flag = 60;
            }
            for (var i = a; i < z; i++)
            {
                if (val[i] != sh[i])
                {
                    // A counter that went up goes out as "+ n" (message 83), so two players counting at
                    // once both count: as absolute values, the two "+1"s crossing would make one.
                    if (nm == "flag" && !full && is_real(val[i]) && is_real(sh[i]) && val[i] > sh[i] && mp_flag_counter(i))
                    {
                        array_push(counters, [i, val[i] - sh[i]]);
                        global.mp_vshadow[v][i] = val[i];
                        continue;
                    }
                    if (!mp_var_local_only(v, i))
                    {
                        if (!started)
                        {
                            mp_begin(20);
                            mp_wu8(0);
                            started = true;
                        }
                        mp_wu8(v);
                        mp_wu16(i);
                        mp_wval(val[i]);
                    }
                    global.mp_vshadow[v][i] = val[i];
                    if (started && buffer_tell(global.mp_msg) > 900)
                    {
                        if (!full)
                            break;
                        mp_wu8(255);
                        mp_send();
                        started = false;
                    }
                }
            }
        }
        else if (val != global.mp_vshadow[v])
        {
            if (!started)
            {
                mp_begin(20);
                mp_wu8(0);
                started = true;
            }
            mp_wu8(v);
            mp_wu16(0);
            mp_wval(val);
            global.mp_vshadow[v] = val;
        }
        if (!full && started && buffer_tell(global.mp_msg) > 900)
            break; // the rest goes out next time
    }
    if (started)
    {
        mp_wu8(255);
        mp_send();
    }
    for (var c = 0; c < array_length(counters); c++)
        mp_send_counter(counters[c][0], counters[c][1]);
}

// Applies shared-state changes that arrived while we were busy.
// (The host re-sends what it applies, since it may have sent its own value for the same
// thing in the meantime: the value the host ends up with is the one everybody gets.)
function mp_vars_apply_queue()
{
    var started = false;
    while (ds_list_size(global.mp_vqueue) > 0)
    {
        var e = ds_list_find_value(global.mp_vqueue, 0);
        ds_list_delete(global.mp_vqueue, 0);
        if (!mp_var_apply(e[0], e[1], e[2], true))
            continue;
        if (global.mp_role == 1)
        {
            if (!started)
            {
                mp_begin(20);
                mp_wu8(0);
                started = true;
            }
            mp_wu8(e[0]);
            mp_wu16(e[1]);
            mp_wval(e[2]);
            if (buffer_tell(global.mp_msg) > 900)
            {
                mp_wu8(255);
                mp_send();
                started = false;
            }
        }
    }
    if (started)
    {
        mp_wu8(255);
        mp_send();
    }
}

// Sends the complete shared state to a newly joined client.
// Sends the complete shared state to one peer, or to everyone when sock is not a peer.
// repair: a drift fix for a player who stays where they are (no move to the host afterwards).
function mp_vars_send_full(sock, repair = false)
{
    mp_vars_reset_shadow();
    mp_begin(20);
    mp_wu8(repair ? 3 : 1);
    var count = 0;
    for (var v = 0; v < global.mp_vcount; v++)
    {
        if (!mp_vars_valid(v))
            continue;
        var val = variable_global_get(global.mp_vname[v]);
        if (global.mp_vlen[v] > 0)
        {
            var isflag = global.mp_vname[v] == "flag";
            for (var i = 0; i < global.mp_vlen[v]; i++)
            {
                if (mp_var_local_only(v, i))
                    continue;
                if (isflag && val[i] == 0)
                    continue;
                mp_wu8(v);
                mp_wu16(i);
                mp_wval(val[i]);
                count++;
                if (buffer_tell(global.mp_msg) > 900)
                {
                    // Keep every message well inside one datagram.
                    mp_wu8(255);
                    mp_vars_send_chunk(sock);
                    mp_begin(20);
                    mp_wu8(2);
                    count = 0;
                }
            }
        }
        else
        {
            mp_wu8(v);
            mp_wu16(0);
            mp_wval(val);
            count++;
        }
    }
    mp_wu8(255);
    mp_vars_send_chunk(sock);
    if (!repair)
    {
        mp_puz_send_all(sock);
        mp_puz_sw_send_all(sock);
    }
}

function mp_vars_send_chunk(sock)
{
    if (is_struct(sock))
        mp_send_to(sock);
    else
        mp_send();
}

function mp_vars_recv(pid, b)
{
    var mode = buffer_read(b, buffer_u8);
    if (mode != 0 && pid != 0)
        return; // full snapshots only come from the host
    if (mode == 1 || mode == 3)
    {
        // Full snapshot: clear our story flags first so we match the host exactly.
        if (variable_global_exists("flag"))
        {
            var nfl = array_length(global.flag);
            for (var i = 60; i < nfl; i++)
                global.flag[i] = 0;
        }
        mp_vars_reset_shadow();
        ds_list_clear(global.mp_vqueue);
        if (mode == 1)
            global.mp_need_warp = 1;
        else
            mp_log("state repaired from the host's");
    }
    if (mode != 0)
        global.mp_inv_needreset = true;
    // The host's copy is the shared one: changes from a client are echoed back to everyone
    // (that client included) in the order the host took them, so two players changing the
    // same thing at once (e.g. both finishing a cutscene) end up with the same value.
    var echo = global.mp_role == 1 && pid != 0 && mode == 0;
    var got = [];
    var ents = [];
    var v0 = buffer_read(b, buffer_u8);
    while (v0 != 255)
    {
        var idx0 = buffer_read(b, buffer_u16);
        array_push(ents, [v0, idx0, mp_rval(b)]);
        v0 = buffer_read(b, buffer_u8);
    }
    // A client whose game was reset (a new file, a save from earlier in the story, the title
    // screen) sends its whole blank state: story progress far back, empty flags, a party of just
    // Kris. Taking any of it breaks the host's world (a cutscene that needs Susie crashed when she
    // vanished from the party), so the whole batch is refused and that player gets the host's state.
    if (echo)
    {
        if (!variable_global_exists("mp_vreset_until"))
            global.mp_vreset_until = array_create(8, 0);
        if (current_time < global.mp_vreset_until[pid])
            return;
        for (var e0 = 0; e0 < array_length(ents); e0++)
        {
            var en = ents[e0];
            if (en[0] < global.mp_vcount && global.mp_vname[en[0]] == "plot" && is_real(en[2]) && variable_global_exists("plot") && is_real(global.plot)
                && en[2] < global.plot && (en[2] == 0 || global.plot - en[2] > 25))
            {
                mp_log("refused a reset from " + global.mp_pname[pid] + " (plot " + string(en[2]) + ", mine " + string(global.plot) + "): sending them my state");
                global.mp_vreset_until[pid] = current_time + 3000;
                var peer = mp_peer_of_pid(pid);
                if (is_struct(peer))
                    mp_vars_send_full(peer);
                return;
            }
        }
    }
    for (var e1 = 0; e1 < array_length(ents); e1++)
    {
        var v = ents[e1][0];
        var idx = ents[e1][1];
        var val = ents[e1][2];
        if (v < global.mp_vcount)
        {
            var took = true;
            if (mode != 0 || mp_vars_can_sync())
                took = mp_var_apply(v, idx, val, mode == 0);
            else
                ds_list_add(global.mp_vqueue, [v, idx, val]);
            if (echo && took)
                array_push(got, [v, idx, val]);
        }
    }
    if (echo && array_length(got) > 0)
    {
        mp_begin(20);
        mp_wu8(0);
        for (var k = 0; k < array_length(got); k++)
        {
            var e = got[k];
            mp_wu8(e[0]);
            mp_wu16(e[1]);
            mp_wval(e[2]);
        }
        mp_wu8(255);
        mp_send();
    }
}

function mp_send_counter(idx, delta)
{
    var mb = global.mp_msg;
    mp_begin(83);
    buffer_write(mb, buffer_u16, idx);
    buffer_write(mb, buffer_s32, delta);
    mp_send();
}

// Message 83: someone's counter flag went up by delta. Added here too, and to the copy last synced,
// so it isn't sent back.
function mp_recv_counter(b)
{
    var idx = buffer_read(b, buffer_u16);
    var delta = buffer_read(b, buffer_s32);
    var v = mp_var_index("flag");
    if (v < 0 || !variable_global_exists("flag") || idx >= array_length(global.flag) || !is_real(global.flag[idx]))
        return;
    global.flag[idx] += delta;
    if (is_array(global.mp_vshadow[v]) && idx < array_length(global.mp_vshadow[v]) && is_real(global.mp_vshadow[v][idx]))
        global.mp_vshadow[v][idx] += delta;
}

// Story flags the chapter's code only ever counts up (or resets to 0): found by scanning each
// chapter's code for flag[n]++ / += 1 / scr_flag_set(n, scr_flag_get(n) + 1) with no other writes.
function mp_flag_counter(idx)
{
    if (!variable_global_exists("mp_flag_counters"))
    {
        var lists = [[],
            [101, 102, 231, 250, 267, 277, 293, 294, 500, 502, 504, 520, 521, 522, 523, 524],
            [65, 66, 101, 102, 267, 272, 347, 423, 458, 462, 500, 522, 526, 919, 924, 925, 926],
            [101, 102, 267, 272, 354, 423, 500, 509, 510, 522, 919, 925, 926, 1003, 1006, 1011, 1025, 1037, 1049, 1051, 1061, 1089, 1096, 1108, 1119, 1122, 1126, 1127, 1128, 1129, 1130, 1171, 1229, 1245, 1255, 1257, 1262, 1277],
            [101, 102, 267, 337, 354, 423, 500, 509, 510, 522, 853, 919, 925, 926, 1037, 1579, 1583, 1594, 1598, 1643, 1661],
            [101, 102, 267, 337, 354, 423, 500, 522, 919, 925, 926, 1037, 1305, 1319, 1340, 1341, 1342, 1364, 1401, 1745, 1824, 1873, 1890, 1904, 1905]];
        var ch = clamp(global.chapter, 0, 5);
        global.mp_flag_counters = array_create(2000, 0);
        var lc = lists[ch];
        for (var i = 0; i < array_length(lc); i++)
            global.mp_flag_counters[lc[i]] = 1;
    }
    return idx >= 0 && idx < 2000 && global.mp_flag_counters[idx] == 1;
}

// Applies one shared value. Returns false if it was refused: in normal play the story only
// moves forward, so a lower plot from an ordinary update is a stale one (e.g. the copy of a
// cutscene that a lagging player is still watching sets the plot it set earlier for the other
// player, after a battle already moved it on, and the other player's cutscene, waiting for
// the newer value, would never finish). Mine is sent back instead. Full snapshots (joining,
// loading a save, the story tools) can still move it back.
function mp_var_apply(v, idx, val, incremental = false)
{
    var nm = global.mp_vname[v];
    if (!variable_global_exists(nm))
        return false;
    var cur = variable_global_get(nm);
    if (is_array(cur))
    {
        if (idx >= array_length(cur))
            return false;
        mp_var_array_write(nm, idx, val);
        if (is_array(global.mp_vshadow[v]) && idx < array_length(global.mp_vshadow[v]))
            global.mp_vshadow[v][idx] = val;
    }
    else
    {
        if (nm == "plot" && incremental && is_real(val) && is_real(cur) && val < cur && !mp_test_has("nomono"))
        {
            mp_log("refused stale plot " + string(val) + " (mine " + string(cur) + ")");
            global.mp_vshadow[v] = val; // differs from mine: mine goes out on the next sync
            return false;
        }
        if (nm == "plot" && cur != val)
            global.mp_plot_remote = global.mp_frame;
        // Gold I earned or spent that hasn't gone out yet stays on top of what comes in: two fights
        // ending together must both pay out.
        var mine = 0;
        if (nm == "gold" && incremental && is_real(val) && is_real(cur) && is_real(global.mp_vshadow[v]))
            mine = cur - global.mp_vshadow[v];
        variable_global_set(nm, val + mine);
        global.mp_vshadow[v] = val;
    }
    return true;
}

// Writes straight into the game's global arrays (no copy-on-write surprises).
function mp_var_array_write(nm, idx, val)
{
    switch (nm)
    {
        case "flag":
            // Bits a friend's game turned on (remembered pickups: scr_mp_plat's follows act only on
            // these, never on a bit my own game set).
            var oldv = global.flag[idx];
            if (is_real(val) && is_real(oldv) && val >= 0 && oldv >= 0 && val < 2147483648 && oldv < 2147483648 && val == floor(val) && oldv == floor(oldv))
            {
                var nb = val & ~oldv;
                if (nb != 0)
                {
                    if (!variable_global_exists("mp_rflagbits"))
                        global.mp_rflagbits = {};
                    var k = string(idx);
                    var had = variable_struct_exists(global.mp_rflagbits, k) ? variable_struct_get(global.mp_rflagbits, k) : 0;
                    variable_struct_set(global.mp_rflagbits, k, had | nb);
                }
            }
            global.flag[idx] = val;
            break;
        case "item":
            global.item[idx] = val;
            break;
        case "keyitem":
            global.keyitem[idx] = val;
            break;
        case "weapon":
            global.weapon[idx] = val;
            break;
        case "armor":
            global.armor[idx] = val;
            break;
        case "litem":
            global.litem[idx] = val;
            break;
        case "phone":
            global.phone[idx] = val;
            break;
        case "char":
            if (global.char[idx] != val && mp_test_has("dbgchar"))
                mp_log("DBGCHAR " + string(idx) + "=" + string(val) + " " + string(debug_get_callstack()));
            global.char[idx] = val;
            break;
        case "hp":
            global.hp[idx] = val;
            break;
        case "maxhp":
            global.maxhp[idx] = val;
            break;
        case "at":
            global.at[idx] = val;
            break;
        case "df":
            global.df[idx] = val;
            break;
        case "mag":
            global.mag[idx] = val;
            break;
        case "guts":
            global.guts[idx] = val;
            break;
        case "charweapon":
            global.charweapon[idx] = val;
            break;
        case "chararmor1":
            global.chararmor1[idx] = val;
            break;
        case "chararmor2":
            global.chararmor2[idx] = val;
            break;
    }
}

// ---------------------------------------------------------------- softlock tools

// Room checkpoints: the shared story state as it was when I entered each of the last rooms, so a
// story event that got stuck can be played again (F9, "Rewind story"). Entering the same room
// again (the mod rebuilding it, or a rewind) keeps the older checkpoint.
function mp_checkpoint_take()
{
    if (!variable_global_exists("mp_ckpt"))
        global.mp_ckpt = [];
    var n = array_length(global.mp_ckpt);
    if (n > 0 && global.mp_ckpt[n - 1].rm == room)
        return;
    if (!variable_global_exists("plot") || !variable_global_exists("mp_vcount"))
        return;
    var vals = array_create(global.mp_vcount, undefined);
    for (var v = 0; v < global.mp_vcount; v++)
    {
        var nm = global.mp_vname[v];
        if (!variable_global_exists(nm))
            continue;
        var val = variable_global_get(nm);
        if (is_array(val))
        {
            var cp = array_create(array_length(val), 0);
            array_copy(cp, 0, val, 0, array_length(val));
            vals[v] = cp;
        }
        else
            vals[v] = val;
    }
    var ex = -99999;
    var ey = 0;
    if (instance_exists(obj_mainchara))
    {
        ex = obj_mainchara.x;
        ey = obj_mainchara.y;
    }
    array_push(global.mp_ckpt, { rm: room, vals: vals, ex: ex, ey: ey });
    if (array_length(global.mp_ckpt) > 3)
        array_delete(global.mp_ckpt, 0, 1);
}

// Only the host (or a single player) changes the shared story state with these tools.
function mp_story_tools_allowed()
{
    return global.mp_role != 2;
}

// Puts the story state back to how it was when I entered this room, for everyone, and enters
// the room again: its story event plays again from the start.
function mp_checkpoint_rewind()
{
    if (!mp_story_tools_allowed())
        return;
    var c = -1;
    if (variable_global_exists("mp_ckpt"))
    {
        for (var i = array_length(global.mp_ckpt) - 1; i >= 0; i--)
        {
            if (global.mp_ckpt[i].rm == room)
            {
                c = global.mp_ckpt[i];
                break;
            }
        }
    }
    if (!is_struct(c) || !instance_exists(obj_mainchara))
    {
        mp_notify("No checkpoint for this room (enter it again first).");
        return;
    }
    for (var v = 0; v < global.mp_vcount; v++)
    {
        var nm = global.mp_vname[v];
        var val = c.vals[v];
        if (is_undefined(val) || !variable_global_exists(nm))
            continue;
        if (is_array(val))
        {
            var cur = variable_global_get(nm);
            var n = min(array_length(val), array_length(cur));
            for (var k = 0; k < n; k++)
            {
                if (cur[k] != val[k])
                    mp_var_array_write(nm, k, val[k]);
            }
        }
        else
            variable_global_set(nm, val);
    }
    mp_log("rewind to checkpoint of " + room_get_name(room) + ", plot " + string(global.plot));
    mp_story_reenter("Story rewound to when you entered this room.", c.ex, c.ey);
}

// Sets the story progress value (global.plot) for everyone and enters the room again.
function mp_story_set(n)
{
    if (!mp_story_tools_allowed() || !variable_global_exists("plot") || !instance_exists(obj_mainchara))
        return;
    global.plot = n;
    mp_log("story progress set to " + string(n));
    mp_story_reenter("Story progress set to " + string(n) + ".", obj_mainchara.x, obj_mainchara.y);
}

// After a story tool changed the shared state: everyone takes the host's state (a full snapshot
// also moves the clients to the host, entering the room again) and the host re-enters the room.
function mp_story_reenter(msg, xx, yy)
{
    if (global.mp_role == 1)
        mp_vars_send_full(-1);
    else
        mp_vars_reset_shadow();
    mp_close_local_dialogue();
    global.interact = 0;
    global.mp_warp_reenter = 1;
    mp_warp(room, xx, yy, 0);
    mp_notify(msg);
}

// Noclip: walk through walls (local, for getting out of a softlock). Only while I am free to walk.
function mp_noclip_on()
{
    return variable_global_exists("mp_noclip") && global.mp_noclip && global.interact == 0;
}

function mp_noclip_toggle()
{
    global.mp_noclip = !global.mp_noclip;
    mp_notify(global.mp_noclip ? "Noclip ON: you walk through walls (F6 to turn off)." : "Noclip OFF.");
}

// Prepended to scr_getchar: in multiplayer, a party member already in the party is not added again.
function mp_party_dup(c)
{
    if (!variable_global_exists("mp_inited") || !mp_on())
        return false;
    for (var i = 0; i < 3; i++)
    {
        if (global.char[i] == c)
        {
            mp_log("scr_getchar(" + string(c) + "): already in the party");
            return true;
        }
    }
    return false;
}

// ---------------------------------------------------------------- touched overworld enemies

// Every player has their own copy of each overworld enemy. The game removes the one that was
// touched only in the toucher's game, so the other players' copy (and a fresh one made when
// they are pulled into the room, or when the mod rebuilds it) went on chasing them after the
// battle and started the same battle again, over and over. The touched enemy is shared by its
// object and its starting point (the same in every copy of the room) and removed everywhere.
// It stays gone until I leave that room, as when you come back to a room in the game.

// Prepended to the enemy's touch event (Chapter 1 obj_chaseenemy, Chapter 2+
// obj_overworldenemy_parent): runs as the enemy.
function mp_enemy_touched()
{
    if (!variable_global_exists("mp_inited") || !mp_on())
        return;
    if (variable_instance_exists(id, "encountered") && encountered != 0)
        return;
    if (mp_test_has("noenemysync"))
        return;
    var nm = object_get_name(object_index);
    mp_log("touched enemy " + nm + " from " + string(xstart) + "," + string(ystart));
    global.mp_my_touch = string(room) + nm + string(xstart) + "," + string(ystart);
    mp_enemy_gone_add(room, nm, xstart, ystart);
    mp_begin(36);
    mp_wu16(room);
    mp_wstr(nm);
    mp_ws16(xstart);
    mp_ws16(ystart);
    mp_send();
}

function mp_enemy_gone_add(rm, nm, xs, ys)
{
    if (!variable_global_exists("mp_gone"))
        global.mp_gone = [];
    array_push(global.mp_gone, [rm, nm, xs, ys]);
    if (array_length(global.mp_gone) > 64)
        array_delete(global.mp_gone, 0, 1);
}

// Removes the enemies that were touched in this room (another player's battle, or before the
// mod rebuilt the room). Called at room start and when another player's touch arrives.
function mp_enemy_gone_apply()
{
    if (!variable_global_exists("mp_gone"))
        return;
    for (var i = 0; i < array_length(global.mp_gone); i++)
    {
        var e = global.mp_gone[i];
        if (e[0] != room)
            continue;
        var o = asset_get_index(e[1]);
        if (o < 0 || !object_exists(o))
            continue;
        with (o)
        {
            if (object_index == o && xstart == e[2] && ystart == e[3])
            {
                mp_log("removing enemy " + e[1] + " touched in another game / before the room was rebuilt");
                instance_destroy(id, false);
            }
        }
    }
}

// Room start: leaving a room for another one brings its enemies back (as in the game).
function mp_enemy_gone_room_start()
{
    if (!variable_global_exists("mp_gone"))
        global.mp_gone = [];
    if (!variable_global_exists("mp_gone_prev_room"))
        global.mp_gone_prev_room = -1;
    var prev = global.mp_gone_prev_room;
    if (prev != room && prev >= 0)
    {
        for (var i = array_length(global.mp_gone) - 1; i >= 0; i--)
        {
            if (global.mp_gone[i][0] == prev)
                array_delete(global.mp_gone, i, 1);
        }
    }
    global.mp_gone_prev_room = room;
    mp_enemy_gone_apply();
}

// obj_mainchara's Draw, in place of Kris's outline sprite while the SOUL shows on the map: my own
// character's sprite, outlined in white (Kris keeps the game's own).
function mp_draw_ow_heart(spr, img, xx, yy, xs, ys, rot, blend, alpha)
{
    if (!mp_on() || !mp_swaps_enabled() || global.mp_cfg_char == 1)
    {
        draw_sprite_ext(spr, img, xx, yy, xs, ys, rot, blend, alpha);
        return;
    }
    var s2 = mp_swap_sprite(sprite_index, 1, global.mp_cfg_char);
    if (s2 < 0 || s2 == sprite_index)
        return;
    // Placed like my character's body (mp_draw_swapped: bottom centre on Kris's).
    var o = sprite_index;
    xx = (xx + (xs * ((sprite_get_width(o) / 2) - sprite_get_xoffset(o)))) - (xs * ((sprite_get_width(s2) / 2) - sprite_get_xoffset(s2)));
    yy = (yy + (ys * (sprite_get_height(o) - sprite_get_yoffset(o)))) - (ys * (sprite_get_height(s2) - sprite_get_yoffset(s2)));
    // As the game's own Kris version: the hero goes dark with a 1-pixel outline in the colour of
    // their SOUL (one sprite pixel is xs screen pixels wide).
    var col = mp_soul_color(global.mp_cfg_char);
    var ox = abs(xs);
    var oy = abs(ys);
    gpu_set_fog(true, col, 0, 0);
    draw_sprite_ext(s2, image_index, xx - ox, yy, xs, ys, rot, c_white, alpha);
    draw_sprite_ext(s2, image_index, xx + ox, yy, xs, ys, rot, c_white, alpha);
    draw_sprite_ext(s2, image_index, xx, yy - oy, xs, ys, rot, c_white, alpha);
    draw_sprite_ext(s2, image_index, xx, yy + oy, xs, ys, rot, c_white, alpha);
    gpu_set_fog(false, c_white, 0, 0);
    draw_sprite_ext(s2, image_index, xx, yy, xs, ys, rot, merge_color(blend, c_black, 0.85), alpha);
}

// The map SOUL (obj_mainchara's battleheart and its outline, at Kris's chest: x + 12, y + 40) on my
// character: in my SOUL's colour, at the same height on my character's body (taller heroes have
// their chest higher). The hit spot (global.heartx/hearty) moves with it.
function mp_ow_heart_dy()
{
    if (!mp_on() || !mp_swaps_enabled() || global.mp_cfg_char == 1)
        return 0;
    var o = sprite_index;
    var s2 = mp_swap_sprite(o, 1, global.mp_cfg_char);
    if (s2 < 0 || s2 == o || sprite_get_height(o) <= 0)
        return 0;
    var feet = image_yscale * (sprite_get_height(o) - sprite_get_yoffset(o));
    var up = feet - 40;
    return round(up - (up * sprite_get_height(s2) / sprite_get_height(o)));
}

function mp_ow_outline2(spr, img, xx, yy, xs, ys, rot, col, alpha)
{
    draw_sprite_ext(spr, img, xx, yy + mp_ow_heart_dy(), xs, ys, rot, col, alpha);
}

function mp_ow_heart_place()
{
    if (!variable_global_exists("mp_inited") || !instance_exists(battleheart))
        return;
    var dy = mp_ow_heart_dy();
    battleheart.y += dy;
    if (battlemode == 1)
        global.hearty = battleheart.y - camera_get_view_y(view_camera[0]);
    with (battleheart)
    {
        if (!variable_instance_exists(id, "mp_spr0"))
            mp_spr0 = sprite_index;
        var want = (mp_on() && mp_swaps_enabled()) ? mp_soul_sprite(mp_spr0, global.mp_cfg_char) : mp_spr0;
        if (sprite_index != want)
        {
            sprite_index = want;
            mp_log("map SOUL sprite for character " + string(global.mp_cfg_char) + " dy=" + string(dy));
        }
    }
}

// Out-of-battle hits (map hazards): in a session, they hit the character I play, in my game. (The
// game would hit Kris, or the whole party, and the shared HP would show it on someone else.)
function mp_ow_hit_target()
{
    if (!mp_on())
        return;
    var me = global.mp_cfg_char;
    for (var s = 0; s < 3; s++)
    {
        if (global.char[s] == me)
        {
            // (Only when my character is out on the map: the game hurts the hero there.)
            if (!is_array(global.charinstance) || s >= array_length(global.charinstance) || !instance_exists(global.charinstance[s]))
                return;
            if (target != s)
                mp_log("map hit: target " + string(target) + " -> my slot " + string(s));
            target = s;
            return;
        }
    }
}

// A character's battle stance sprite (-1 if this chapter has none).
function mp_battle_idle_sprite(ch)
{
    var names = ["", "spr_krisb_idle", "spr_susieb_idle", "spr_ralseib_idle", "spr_noelleb_idle"];
    if (ch < 1 || ch >= array_length(names))
        return -1;
    var s = asset_get_index(names[ch]);
    if (s < 0 && ch == 3)
        s = asset_get_index("spr_ralsei_idle");
    return (s >= 0 && sprite_exists(s)) ? s : -1;
}

// obj_hallway_mirror's End Step, after it copied Kris's sprite onto the reflection: mine instead.
function mp_mirror_reflect_me()
{
    if (mp_on() && mp_swaps_enabled() && global.mp_cfg_char != 1)
    {
        with (shadow)
            sprite_index = mp_swap_sprite(sprite_index, 1, global.mp_cfg_char);
    }
    mp_mirror_reflect_others();
}

// The same mirror reflects the other players in the room too: one reflection (a marker, like the
// game's own) per player figure, placed and flipped the way the game does it for Kris.
function mp_mirror_reflect_others()
{
    if (!variable_instance_exists(id, "mp_refl"))
        mp_refl = [];
    var list = [];
    if (mp_on() && global.mp_mg == "")
    {
        with (obj_mp_ghost)
        {
            if (pid >= 0 && !leaving && fade > 0 && sprite_exists(sprite_index) && !mp_ghost_fighting(pid))
                array_push(list, id);
        }
    }
    while (array_length(mp_refl) < array_length(list))
        array_push(mp_refl, scr_marker(0, 0, shadow.sprite_index));
    for (var i = array_length(mp_refl) - 1; i >= 0; i--)
    {
        var m = mp_refl[i];
        if (!instance_exists(m))
        {
            array_delete(mp_refl, i, 1);
            continue;
        }
        if (i >= array_length(list))
        {
            instance_destroy(m);
            array_delete(mp_refl, i, 1);
            continue;
        }
        var g = list[i];
        m.x = g.x;
        m.y = 192 - g.y;
        m.sprite_index = mp_mirror_flip_sprite(g.sprite_index);
        m.image_index = g.image_index;
        m.image_xscale = shadow.image_xscale;
        m.image_yscale = shadow.image_yscale;
        m.image_alpha = g.fade;
        m.depth = shadow.depth;
    }
}

// Facing down in the room is facing up in the mirror (and the other way round), by sprite name:
// spr_krisd / spr_krisu, spr_..._down / spr_..._up.
function mp_mirror_flip_sprite(spr)
{
    if (!variable_global_exists("mp_mflip"))
        global.mp_mflip = [];
    if (spr < array_length(global.mp_mflip) && global.mp_mflip[spr] != -2)
        return global.mp_mflip[spr];
    while (array_length(global.mp_mflip) <= spr)
        array_push(global.mp_mflip, -2);
    var n = sprite_get_name(spr);
    var o = -1;
    if (string_pos("_down", n) > 0)
        o = asset_get_index(string_replace(n, "_down", "_up"));
    else if (string_pos("_up", n) > 0)
        o = asset_get_index(string_replace(n, "_up", "_down"));
    else
    {
        var last = string_char_at(n, string_length(n));
        var base = string_copy(n, 1, string_length(n) - 1);
        if (last == "d")
            o = asset_get_index(base + "u");
        else if (last == "u")
            o = asset_get_index(base + "d");
    }
    var r = (o >= 0 && sprite_exists(o)) ? o : spr;
    global.mp_mflip[spr] = r;
    return r;
}

// ---------------------------------------------------------------- shared puzzles

// Pushable blocks (Chapter 1 box puzzles): a push in one game moves the same block in every game in
// that room (message 80, relayed by the host), and someone entering the room finds the blocks where
// they were left. When nobody is in a room any more its blocks go back to their places, as the game
// does when you leave the room.
function mp_puz_key(rm, xs, ys)
{
    return string(rm) + ":" + string(round(xs)) + ":" + string(round(ys));
}

function mp_puz_dx(dir)
{
    return dir == 1 ? 8 : (dir == 3 ? -8 : 0);
}

function mp_puz_dy(dir)
{
    return dir == 0 ? 8 : (dir == 2 ? -8 : 0);
}

// obj_pushableblock User Event 0, once the push goes ahead (self: the block).
function mp_puz_pushed()
{
    if (!variable_global_exists("mp_inited") || !mp_on())
        return;
    variable_struct_set(global.mp_puz, mp_puz_key(room, xstart, ystart), [x + 5 * mp_puz_dx(movedir), y + 5 * mp_puz_dy(movedir)]);
    mp_begin(80);
    mp_wu16(room);
    mp_ws16(xstart);
    mp_ws16(ystart);
    mp_ws16(x);
    mp_ws16(y);
    mp_wu8(movedir);
    mp_send();
}

function mp_puz_recv(sender, b)
{
    var rm = buffer_read(b, buffer_u16);
    var xs = buffer_read(b, buffer_s16);
    var ys = buffer_read(b, buffer_s16);
    var sx = buffer_read(b, buffer_s16);
    var sy = buffer_read(b, buffer_s16);
    var dir = buffer_read(b, buffer_u8);
    variable_struct_set(global.mp_puz, mp_puz_key(rm, xs, ys), [sx + 5 * mp_puz_dx(dir), sy + 5 * mp_puz_dy(dir)]);
    if (room != rm)
        return;
    var bo = mp_puz_block_obj();
    if (bo < 0)
        return;
    with (bo)
    {
        if (round(xstart) == xs && round(ystart) == ys)
        {
            // (Only the block moves here: the push and its pause belong to the other player.)
            x = sx;
            y = sy;
            movecourse = 0;
            if (dir < 4)
            {
                mp_rmove = 5;
                mp_rdir = dir;
            }
        }
    }
    mp_log("puzzle: player " + string(sender) + " pushed the block from " + string(xs) + "," + string(ys));
}

// The pushable block object of this chapter (Chapter 1 obj_pushableblock, Chapter 5 obj_pushable_block).
function mp_puz_block_obj()
{
    var bo = asset_get_index("obj_pushableblock");
    if (bo < 0)
        bo = asset_get_index("obj_pushable_block");
    return bo;
}

// The host, to someone who just joined (with the shared state): where the blocks of the rooms that
// players are in were left (message 80 with direction 255: put there, no push).
function mp_puz_send_all(sock)
{
    var ks = variable_struct_get_names(global.mp_puz);
    for (var i = 0; i < array_length(ks); i++)
    {
        var parts = string_split(ks[i], ":");
        var p = variable_struct_get(global.mp_puz, ks[i]);
        if (array_length(parts) != 3 || !is_array(p))
            continue;
        mp_begin(80);
        mp_wu16(real(parts[0]));
        mp_ws16(real(parts[1]));
        mp_ws16(real(parts[2]));
        mp_ws16(p[0]);
        mp_ws16(p[1]);
        mp_wu8(255);
        mp_vars_send_chunk(sock);
    }
    if (array_length(ks) > 0)
        mp_log("puzzle: sent " + string(array_length(ks)) + " block places to a newcomer");
}

// Prepended to the pushable block's Step: another player's push, played here.
function mp_puz_block_step()
{
    if (!variable_instance_exists(id, "mp_rmove") || mp_rmove <= 0)
        return;
    mp_rmove -= 1;
    x += mp_puz_dx(mp_rdir);
    y += mp_puz_dy(mp_rdir);
    if (object_get_name(object_index) == "obj_pushableblock")
        sprite_index = asset_get_index("spr_npc_block");
    else if (mp_rmove == 0 && variable_instance_exists(id, "flag") && flag > 0)
        global.flag[flag] = (x * 10000) + y;   // (Chapter 5 blocks keep their place in a flag)
}

// Appended to obj_pushableblock's Create: where the others left it.
function mp_puz_block_create()
{
    if (!variable_global_exists("mp_inited") || !instance_exists(id))
        return;
    var k = mp_puz_key(room, xstart, ystart);
    if (variable_struct_exists(global.mp_puz, k))
    {
        var p = variable_struct_get(global.mp_puz, k);
        x = p[0];
        y = p[1];
    }
}

function mp_puz_forget_tick()
{
    // (Not while someone's room isn't known yet: a newcomer gets the block places before it hears
    // where everyone is.)
    for (var q = 0; q < 8; q++)
    {
        if (q != global.mp_myid && global.mp_pconn[q] && global.mp_proom[q] < 0)
            return;
    }
    var ks = variable_struct_get_names(global.mp_puz);
    for (var i = 0; i < array_length(ks); i++)
    {
        var rm = real(string_copy(ks[i], 1, string_pos(":", ks[i]) - 1));
        var used = rm == room;
        for (var j = 0; j < 8 && !used; j++)
        {
            if (j != global.mp_myid && global.mp_pconn[j] && global.mp_proom[j] == rm)
                used = true;
        }
        if (!used)
            variable_struct_remove(global.mp_puz, ks[i]);
    }
    var ss = variable_struct_get_names(global.mp_puz_sw);
    for (var i2 = 0; i2 < array_length(ss); i2++)
    {
        var rm2 = real(ss[i2]);
        var used2 = rm2 == room;
        for (var j2 = 0; j2 < 8 && !used2; j2++)
        {
            if (j2 != global.mp_myid && global.mp_pconn[j2] && global.mp_proom[j2] == rm2)
                used2 = true;
        }
        if (!used2)
            variable_struct_remove(global.mp_puz_sw, ss[i2]);
    }
}

// Floor tiles that react to the player standing on them (Chapter 1: the glowing tiles of the timed
// puzzles, the block puzzle's tiles): the other players' figures in my room press them too, in my
// game, from where they stand (their feet), exactly as the game does for my own character
// (the tile's User Event 7 every frame someone stands on it). No message needed: every game sees
// the same players at the same places.
function mp_puz_tiles_tick()
{
    if (!mp_on() || mp_in_battle_scene() || global.mp_sstate == 5)
        return;
    var names = global.mp_puz_tile_objs;
    for (var t = 0; t < array_length(names); t++)
    {
        var to = names[t];
        if (to < 0 || !instance_exists(to))
            continue;
        with (obj_mp_ghost)
        {
            if (pid < 0 || leaving || !visible || !sprite_exists(sprite_index) || global.mp_proom[pid] != room || mp_ghost_fighting(pid))
                continue;
            var fx1 = bbox_left + 4;
            var fx2 = bbox_right - 4;
            var fy1 = bbox_bottom - 8;
            var fy2 = bbox_bottom;
            with (to)
            {
                if (rectangle_in_rectangle(fx1, fy1, fx2, fy2, bbox_left, bbox_top, bbox_right, bbox_bottom) != 0)
                    event_user(7);
            }
        }
    }
}

// Switches (Chapter 1: the eye switches, the hourglass that starts a tile puzzle): pressing one in my
// game presses the same one in every game in the room (message 81, relayed by the host).
// Prepended to the switch's User Event 0 (self: the switch).
function mp_puz_switch_used()
{
    if (!variable_global_exists("mp_inited") || !mp_on() || global.mp_puz_remote)
        return;
    mp_begin(81);
    mp_wu16(room);
    mp_wu16(object_index);
    mp_ws16(xstart);
    mp_ws16(ystart);
    mp_wu8(global.facing);
    mp_send();
    mp_puz_sw_note(room, object_index, round(xstart), round(ystart), global.facing);
}

// Switches whose presses leave a state in the room (Chapter 1's eye switches and suits buttons;
// not the timed ones: traffic lights, the hourglass): every game keeps the room's presses, in order,
// while someone is in that room. Whoever comes into the room later (entering it, or joining the
// session: the host sends them) plays them back once on entering, so their room shows what the
// others' rooms show. Simplest choice: the presses themselves, played again, not each puzzle's state.
function mp_puz_sw_note(rm, oi, xs, ys, fc)
{
    var keep = false;
    for (var q = 0; q < array_length(global.mp_puz_sw_objs); q++)
    {
        if (global.mp_puz_sw_objs[q] == oi)
            keep = true;
    }
    if (!keep)
        return;
    var k = string(rm);
    if (!variable_struct_exists(global.mp_puz_sw, k))
        variable_struct_set(global.mp_puz_sw, k, []);
    array_push(variable_struct_get(global.mp_puz_sw, k), [oi, xs, ys, fc]);
}

function mp_puz_sw_play(oi, xs, ys, fc)
{
    if (!object_exists(oi))
        return;
    global.mp_puz_remote = 1;
    var f0 = global.facing;
    global.facing = fc;
    with (oi)
    {
        if (round(xstart) == xs && round(ystart) == ys)
            event_user(0);
    }
    global.facing = f0;
    global.mp_puz_remote = 0;
}

// Every frame: on entering a room (once it has been built), play back the presses kept for it.
function mp_puz_sw_tick()
{
    if (global.mp_puz_sw_room == room || !instance_exists(obj_mainchara) || mp_in_battle_scene())
        return;
    global.mp_puz_sw_room = room;
    var k = string(room);
    if (!mp_on() || !variable_struct_exists(global.mp_puz_sw, k))
        return;
    var l = variable_struct_get(global.mp_puz_sw, k);
    for (var i = 0; i < array_length(l); i++)
        mp_puz_sw_play(l[i][0], l[i][1], l[i][2], l[i][3]);
    if (array_length(l) > 0)
        mp_log("puzzle: played back " + string(array_length(l)) + " switch presses kept for this room");
}

// The host, to someone who just joined: the kept presses (message 81, facing + 128: keep it, and play
// it only if already in that room).
function mp_puz_sw_send_all(sock)
{
    var ks = variable_struct_get_names(global.mp_puz_sw);
    var n = 0;
    for (var i = 0; i < array_length(ks); i++)
    {
        var l = variable_struct_get(global.mp_puz_sw, ks[i]);
        for (var j = 0; j < array_length(l); j++)
        {
            mp_begin(81);
            mp_wu16(real(ks[i]));
            mp_wu16(l[j][0]);
            mp_ws16(l[j][1]);
            mp_ws16(l[j][2]);
            mp_wu8(l[j][3] + 128);
            mp_vars_send_chunk(sock);
            n += 1;
        }
    }
    if (n > 0)
        mp_log("puzzle: sent " + string(n) + " kept switch presses to a newcomer");
}

function mp_puz_switch_recv(sender, b)
{
    var rm = buffer_read(b, buffer_u16);
    var oi = buffer_read(b, buffer_u16);
    var xs = buffer_read(b, buffer_s16);
    var ys = buffer_read(b, buffer_s16);
    var fc = buffer_read(b, buffer_u8);
    if (fc >= 128)
    {
        // (A kept press sent to me on joining: played now only if my room is already that room.)
        fc -= 128;
        mp_puz_sw_note(rm, oi, xs, ys, fc);
        if (room == rm && global.mp_puz_sw_room == room && !mp_in_battle_scene())
            mp_puz_sw_play(oi, xs, ys, fc);
        return;
    }
    mp_puz_sw_note(rm, oi, xs, ys, fc);
    if (room != rm || !object_exists(oi) || mp_in_battle_scene() || global.mp_sstate == 5)
        return;
    global.mp_puz_remote = 1;
    // (Pressed facing the way they faced: Chapter 2's traffic lights only work when not pressed
    // from above.)
    var f0 = global.facing;
    global.facing = fc;
    with (oi)
    {
        if (round(xstart) == xs && round(ystart) == ys)
        {
            event_user(0);
            mp_log("puzzle: player " + string(sender) + " used " + object_get_name(oi));
        }
    }
    global.facing = f0;
    global.mp_puz_remote = 0;
}

// Floor switches that look for my character on them (Chapter 2 `obj_alleySwitch`): true when
// another player in my room stands on this one (self: the switch). Checked with my own character's
// collision mask put where they really stand, so it is the same test their game makes.
function mp_puz_ghost_here()
{
    if (!variable_global_exists("mp_inited") || !mp_on() || global.mp_sstate == 5 || !instance_exists(obj_mainchara))
        return false;
    var sw = id;
    var hit = false;
    for (var p = 0; p < 8 && !hit; p++)
    {
        // (Not someone in a fight or a cutscene, nor a hidden figure: a player watching another one.)
        if (p == global.mp_myid || !global.mp_pconn[p] || global.mp_proom[p] != room || (global.mp_pstate[p] & 3) != 0 || !global.mp_pvis[p])
            continue;
        var px = global.mp_pix[p];
        var py = global.mp_piy[p];
        // (While I watch someone my character has an empty mask: the test uses its real one.)
        var msk = (variable_global_exists("mp_spec_masked") && global.mp_spec_masked) ? global.mp_spec_mask : -2;
        with (obj_mainchara)
        {
            var ox = x;
            var oy = y;
            var om = mask_index;
            if (msk != -2)
                mask_index = msk;
            x = px;
            y = py;
            hit = place_meeting(x, y, sw);
            x = ox;
            y = oy;
            mask_index = om;
        }
    }
    return hit;
}


// ---------------------------------------------------------------- Game Over: Continue for everyone

// Whoever continues first on the Game Over screen continues for everyone who is on it (message
// 82). Both ways of continuing count: Z pressed four times while the SOUL breaks (room_gameover,
// obj_gameover_init's quick retry) and CONTINUE on the choice that follows (PLACE_FAILURE,
// DEVICE_FAILURE). The others' games then do the same: the quick retry if they're still on the
// breaking SOUL, CONTINUE if they're at the choice. (GIVE UP stays each player's own.) Each game
// reloads its own save; clients meet the host once it has reloaded (mp_on_save_loaded).
function mp_gameover_room()
{
    var n = room_get_name(room);
    return string_pos("room_gameover", n) == 1 || n == "PLACE_FAILURE";
}

function mp_gameover_tick()
{
    if (!mp_on() || !mp_gameover_room())
    {
        global.mp_go_sent = 0;
        global.mp_go_remote = 0;
        return;
    }
    var gi = asset_get_index("obj_gameover_init");
    var df = asset_get_index("DEVICE_FAILURE");
    var mine = false;
    if (gi >= 0 && instance_exists(gi))
    {
        with (gi)
        {
            if (global.mp_go_remote && !global.mp_go_sent && timer >= 80 && timer < 149)
            {
                Z_COUNT = 4;   // (its Step then retries, as after four Z presses)
                global.mp_go_sent = 1;
                mp_log("game over: retrying with the others");
            }
            else if (Z_COUNT >= 4)
                mine = true;
        }
    }
    if (df >= 0 && instance_exists(df))
    {
        var ev = df.EVENT;
        if (!variable_global_exists("mp_go_ev") || global.mp_go_ev != ev)
        {
            global.mp_go_ev = ev;
            mp_log("game over: choice screen step " + string(ev) + " (choice " + string(global.choice) + ")");
        }
        if (global.mp_go_remote && !global.mp_go_sent && ev == 5 && global.choice != 0)
        {
            var dc = asset_get_index("DEVICE_CHOICE");
            if (dc >= 0)
            {
                with (dc)
                    instance_destroy();
            }
            global.choice = 0;
            global.mp_go_sent = 1;
            mp_log("game over: continuing with the others");
            return;
        }
        if (global.choice == 0 && ev >= 5 && ev < 26)
            mine = true;
    }
    if (mine && !global.mp_go_sent)
    {
        global.mp_go_sent = 1;
        mp_begin(82);
        mp_send();
        mp_log("game over: I continue, for everyone");
    }
}

// From scr_load (prepended, before the wipe return or the reload): continuing from the Game Over
// screen is what just happened if I'm still on it.
function mp_gameover_continued()
{
    if (!variable_global_exists("mp_inited") || !mp_on() || !mp_gameover_room() || global.mp_go_sent)
        return;
    global.mp_go_sent = 1;
    mp_begin(82);
    mp_send();
    mp_flush();
    mp_log("game over: I continue, for everyone");
}

function mp_gameover_recv(sender)
{
    if (!mp_gameover_room() || global.mp_go_sent)
        return;
    global.mp_go_remote = 1;
    mp_log(global.mp_pname[sender] + " chose CONTINUE");
}
