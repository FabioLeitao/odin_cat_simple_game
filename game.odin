#+feature dynamic-literals      // necessario para permitir dynamic allocators, com risco de memory leak
package cat

import rl "vendor:raylib"
import "core:mem"               // necessario para previnir memory leak rastreando uso de allocators pra devolver pro OS
import "core:fmt"               // necessario para formatar strings do debug de memory allocator
import "core:encoding/json"     // necessario pra exportar o nivel como json
import "core:os"                // necessario pra interagir com os, como escrever o arquivo json de nivel

Animation_Name :: enum {
    Idle,
    Run,
}

Animation :: struct {                               // Arruma as variaveis do objeto animação numa struct
    texture: rl.Texture2D,
    num_frames: int,
    frame_timer: f32,
    current_frame: int,
    frame_length: f32,
    name: Animation_Name,
}

platform_collider :: proc(pos: rl.Vector2) -> rl.Rectangle {
    return {
        pos.x, pos.y,
        96, 16
    }
}

update_animation :: proc(a: ^Animation) {
    a.frame_timer += rl.GetFrameTime()              // Calcula do frame da animação do personagem

    if a.frame_timer > a.frame_length {
       a.current_frame += 1
       a.frame_timer = 0

       if a.current_frame == a.num_frames {
           a.current_frame = 0
       }
   }
}

draw_animation :: proc(a: Animation, pos: rl.Vector2, flip: bool) {
   width := f32(a.texture.width)        // Calcula e arruma a escala do personagem
   height := f32(a.texture.height)      // Calcula e arruma a escala do personagem

   source := rl.Rectangle {             // Posiciona o personagem
       x = f32(a.current_frame) * width / f32(a.num_frames),  // Anima o personagem substituindo pelo frame do png
       y = 0,
       width = width / f32(a.num_frames),
       height = height,
   }

   if flip {                                        // Testa se tem de inverter o frame do personagem
       source.width = -source.width     // Espelha o frame do personagem desenhando invertido
   }

   dest := rl.Rectangle {               // Anima o personagem com os quadros do png
       x = pos.x,
       y = pos.y,
       width = width / f32(a.num_frames),
       height = height                  // Ajusta a escala do personagem
   }

   rl.DrawTexturePro(a.texture, source, dest, {dest.width/2, dest.height}, 0, rl.WHITE)  // Desenha um frame do personagem na raiz
}

PixelWindowHeight :: 180

Level :: struct {
    platforms: [dynamic]rl.Vector2
}

Game_State :: struct {
    player_pos: rl.Vector2,
    player_vel: rl.Vector2,
    player_grounded: bool,
    player_flip: bool,
    current_anim: Animation,
    level: Level,
    platform_texture: rl.Texture2D,
    player_run: Animation,
    player_idle: Animation,
    editing: bool,
}

game_init :: proc(track: ^mem.Tracking_Allocator) -> Game_State {
    rl.InitWindow(1280, 720, "My Cat Game")
    rl.SetWindowPosition(200, 200)
    rl.SetWindowState({.WINDOW_RESIZABLE})
    rl.SetTargetFPS(60)

    player_run := Animation {
        texture = rl.LoadTexture("cat_run.png"),
        num_frames = 4,
        frame_length = 0.1,
        name = .Run,
    }

    player_idle := Animation {
        texture = rl.LoadTexture("cat_idle.png"),
        num_frames = 2,
        frame_length = 0.5,
        name = .Idle,
    }

    current_anim := player_idle

    level: Level

    level_data, read_err := os.read_entire_file("level.json", context.temp_allocator)
    if read_err == nil {
        if json.unmarshal(level_data, &level) != nil {
            append(&level.platforms, rl.Vector2 { -20, 20 })
        }
    } else {
        append(&level.platforms, rl.Vector2 { -20, 20 })
    }

    platform_texture := rl.LoadTexture("platform.png")

    return Game_State {
        player_pos = {0, 0},
        player_vel = {0, 0},
        player_grounded = false,
        player_flip = false,
        current_anim = current_anim,
        level = level,
        platform_texture = platform_texture,
        player_run = player_run,
        player_idle = player_idle,
        editing = false,
    }
}

game_update :: proc(state: ^Game_State, dt: f32) {
    // Input
    if rl.IsKeyDown(.LEFT) {
        state.player_flip = true
        state.player_vel.x = -100
        if state.current_anim.name != .Run {
            state.current_anim = state.player_run
        }
    } else if rl.IsKeyDown(.RIGHT) {
        state.player_flip = false
        state.player_vel.x = 100
        if state.current_anim.name != .Run {
            state.current_anim = state.player_run
        }
    } else {
        state.player_vel.x = 0
        if state.current_anim.name != .Idle {
            state.current_anim = state.player_idle
        }
    }

    if state.player_grounded && rl.IsKeyPressed(.SPACE) {
        state.player_vel.y = -300
    }

    // Physics
    state.player_vel.y += 1000 * dt
    state.player_pos += state.player_vel * dt

    player_feet_collider := rl.Rectangle {
        state.player_pos.x - 4,
        state.player_pos.y - 4,
        8,
        4,
    }

    state.player_grounded = false

    for platform in state.level.platforms {
        if rl.CheckCollisionRecs(player_feet_collider, platform_collider(platform)) && state.player_vel.y > 0 {
            state.player_vel.y = 0
            state.player_pos.y = platform.y - 4  // Fix: offset by collider height
            state.player_grounded = true
        }
    }

    update_animation(&state.current_anim)

    // Editor mode
    if rl.IsKeyPressed(.F2) {
        state.editing = !state.editing
    }

    if state.editing {
        mp := rl.GetScreenToWorld2D(rl.GetMousePosition(), rl.Camera2D {
            zoom = f32(rl.GetScreenHeight()) / PixelWindowHeight,
            offset = {f32(rl.GetScreenWidth()/2), f32(rl.GetScreenHeight()/2)},
            target = state.player_pos,
        })

        if rl.IsMouseButtonPressed(.LEFT) {
            append(&state.level.platforms, mp)
        }

        if rl.IsMouseButtonPressed(.RIGHT) {
            for p, idx in state.level.platforms {
                if rl.CheckCollisionPointRec(mp, platform_collider(p)) {
                    unordered_remove(&state.level.platforms, idx)
                    break
                }
            }
        }
    }
}

game_draw :: proc(state: Game_State) {
    rl.BeginDrawing()
    rl.ClearBackground({110, 184, 168, 255})

    screen_height := f32(rl.GetScreenHeight())
    camera := rl.Camera2D {
        zoom = screen_height / PixelWindowHeight,
        offset = {f32(rl.GetScreenWidth()/2), f32(rl.GetScreenHeight()/2)},
        target = state.player_pos,
    }

    rl.BeginMode2D(camera)
    draw_animation(state.current_anim, state.player_pos, state.player_flip)
    for platform in state.level.platforms {
        rl.DrawTextureV(state.platform_texture, platform, rl.WHITE)
    }

    if state.editing {
        mp := rl.GetScreenToWorld2D(rl.GetMousePosition(), camera)
        rl.DrawTextureV(state.platform_texture, mp, rl.WHITE)
    }

    rl.EndMode2D()

    rl.EndDrawing()
}

game_shutdown :: proc(state: Game_State) {
    rl.UnloadTexture(state.platform_texture)
    rl.UnloadTexture(state.player_run.texture)
    rl.UnloadTexture(state.player_idle.texture)
    rl.CloseWindow()

    marshal_data, marshal_err := json.marshal(state.level, allocator = context.temp_allocator)
    if marshal_err == nil {
        write_err := os.write_entire_file("level.json", marshal_data)
        _ = write_err
    }

    free_all(context.temp_allocator)
    // Note: level.platforms allocated with tracking allocator, will be tracked
}

main :: proc() {
    track: mem.Tracking_Allocator
    mem.tracking_allocator_init(&track, context.allocator)
    // Use tracking allocator only for level allocations, not globally
    level_allocator := mem.tracking_allocator(&track)

    defer {
        for _, entry in track.allocation_map {
            fmt.eprintf("%v leaked %v bytes\n", entry.location, entry.size)
        }
        for entry in track.bad_free_array {
            fmt.eprintf("%v bad free\n", entry.location)
        }
        mem.tracking_allocator_destroy(&track)
    }

    // Temporarily use tracking allocator for level init
    original_allocator := context.allocator
    context.allocator = level_allocator

    state := game_init(&track)

    // Restore original allocator for game loop
    context.allocator = original_allocator

    for !rl.WindowShouldClose() {
        dt := rl.GetFrameTime()
        game_update(&state, dt)
        game_draw(state)
        free_all(context.temp_allocator)
    }

    game_shutdown(state)
}
