' ============================================================
'  ENDLESS DAY / NIGHT CYCLE ON THE SEA  |  QB64PE
'  Sunset -> Moonrise -> NIGHT (moon up = night) -> Dawn -> Sunset
'  Graphical statements only · no sprites · no images
' ============================================================
Const W = 1024, H = 768
Const HORIZON = 430
Const SUNR = 78, MOONR = 44

Screen _NewImage(W, H, 32)
_ScreenMove 80, 30
Randomize Timer

CYCLE = 1440 ' ~48 s @30fps
frame = 0

Do
    _Limit 30
    p = (frame Mod CYCLE) / CYCLE

    ' --------------------------------------------------------
    '  PHASE HELPERS
    ' --------------------------------------------------------
    sunVis = 0: moonVis = 0: dawn = 0: dusk = 0

    ' SUN: sets early (0.00 -> 0.40), returns at very end
    If p < 0.40 Then
        sunVis = 1 - Sin((p / 0.40) * 3.14159 / 2) ^ 2
        sunY = 300 + (p / 0.40) * 170
        sunX = 340 + (p / 0.40) * 172
    ElseIf p > 0.96 Then
        q = (p - 0.96) / 0.04
        sunVis = Sin(q * 3.14159 / 2) ^ 2
        sunY = 470 - q * 170
        sunX = 512 - q * 172
    End If

    ' MOON: rises 0.34 -> sets 0.96  (NIGHT while visible)
    If p > 0.34 And p < 0.96 Then
        m = (p - 0.34) / 0.62
        moonVis = Sin(m * 3.14159) ^ 0.7
        moonY = HORIZON + 60 - m * 320
        moonX = 690 - m * 120
    End If

    ' Warm dusk only while sun is going down
    dusk = Sin(_Min(p / 0.40, 1) * 3.14159)

    ' Dawn ONLY after moon has set
    If p > 0.94 Then dawn = Sin(((p - 0.94) / 0.06) * 3.14159)

    ' ---- DARKNESS: locked to moon being up ----
    ' Fade to night as moon rises, stay night until moon sets
    If p < 0.34 Then
        d = Sin(_Min(p / 0.34, 1) * 3.14159 / 2) ^ 2 ' 0 -> 1
    ElseIf p < 0.94 Then
        d = 1 ' FULL NIGHT
    Else
        d = 1 - Sin(((p - 0.94) / 0.06) * 3.14159 / 2) ^ 2 ' 1 -> 0
    End If
    d = d * d * (3 - 2 * d) ' smooth ease

    ' ================= SKY GRADIENT =================
    For y = 0 To HORIZON
        u = y / HORIZON

        dr = 35 + 220 * u ^ 1.5
        dg = 90 + 130 * u ^ 2.0
        db = 165 - 45 * u

        warm = dusk + dawn
        If warm > 1 Then warm = 1
        dr = dr + (255 - dr) * warm * 0.55 * (1 - d)
        dg = dg + (165 - dg) * warm * 0.45 * (1 - d)
        db = db + (95 - db) * warm * 0.35 * (1 - d)

        nr = 3 + 12 * u
        ng = 5 + 16 * u
        nb = 20 + 32 * u

        r = dr + (nr - dr) * d
        g = dg + (ng - dg) * d
        b = db + (nb - db) * d
        Line (0, y)-(W - 1, y), _RGB32(r, g, b)
    Next

    ' ---------- STARS ----------
    If d > 0.30 Then
        starA = (d - 0.30) / 0.70 * 255
        For s = 1 To 85
            sx = (s * 137 + 41) Mod W
            sy = (s * 89 + 17) Mod (HORIZON - 50)
            tw = 0.55 + 0.45 * Sin(frame * 0.06 + s * 1.7)
            PSet (sx, sy), _RGBA32(225, 238, 255, starA * tw)
        Next
    End If

    ' ================= SUN =================
    If sunVis > 0.01 Then
        For rad = SUNR * 3 To SUNR Step -2
            a = 1 - (rad - SUNR) / (SUNR * 2)
            If a < 0 Then a = 0
            Circle (sunX, sunY), rad, _
                _RGBA32(255, 190, 90, a * 48 * sunVis)
        Next
        For rad = SUNR To 1 Step -1
            q = rad / SUNR
            Circle (sunX, sunY), rad, _
                _RGBA32(255, 245 - 55 * q, 180 - 140 * q, 255 * sunVis)
        Next
    End If

    ' ================= MOON (rising) =================
    If moonVis > 0.01 Then
        For rad = MOONR * 3 To MOONR Step -2
            a = 1 - (rad - MOONR) / (MOONR * 2)
            If a < 0 Then a = 0
            Circle (moonX, moonY), rad, _
                _RGBA32(200, 220, 255, a * 38 * moonVis)
        Next
        For rad = MOONR To 1 Step -1
            q = rad / MOONR
            Circle (moonX, moonY), rad, _
                _RGBA32(225 + 25 * (1 - q), 232 + 20 * (1 - q), 255, 255 * moonVis)
        Next
        Circle (moonX - 12, moonY - 8), 7, _RGBA32(170, 185, 215, 70 * moonVis)
        Circle (moonX + 10, moonY + 6), 5, _RGBA32(170, 185, 215, 60 * moonVis)
        Circle (moonX - 4, moonY + 14), 4, _RGBA32(170, 185, 215, 50 * moonVis)
    End If

    ' ================= DISTANT BIRDS =================
    For b = 1 To 5
        bx = ((b * 165 + frame * 0.55) Mod (W + 220)) - 110
        by = 250 + b * 14 + Sin(frame * 0.025 + b * 0.9) * 16
        wing = 7 + 3 * Sin(frame * 0.14 + b * 1.3)
        bc = _RGBA32(30 + 20 * (1 - d), 25 + 15 * (1 - d), 40, 190)
        Line (bx - wing, by - wing * 0.35)-(bx, by), bc
        Line (bx, by)-(bx + wing, by - wing * 0.35), bc
    Next

    ' ================= SEA GRADIENT =================
    For y = HORIZON To H - 1
        u = (y - HORIZON) / (H - HORIZON)
        dr = 92 - 72 * u
        dg = 60 - 44 * u
        db = 100 - 55 * u
        warm = dusk + dawn: If warm > 1 Then warm = 1
        dr = dr + (150 - dr) * warm * 0.35 * (1 - d)
        dg = dg + (95 - dg) * warm * 0.25 * (1 - d)

        nr = 3 + 6 * u
        ng = 8 + 10 * u
        nb = 20 + 18 * u

        r = dr + (nr - dr) * d
        g = dg + (ng - dg) * d
        b = db + (nb - db) * d
        Line (0, y)-(W - 1, y), _RGB32(r, g, b)
    Next

    ' ================= SHIMMER (SLOWER) =================
    If sunVis > 0.01 Then
        For y = HORIZON To H - 1
            dy = y - HORIZON
            spread = 15 + dy * 0.40
            fall = 1 - dy / (H - HORIZON) * 0.72
            For k = 1 To 7
                drift = Sin(frame * 0.032 + dy * 0.08 + k * 2.1) * 12
                x = sunX + drift + (Rnd * 2 - 1) * spread * 0.5
                lolo = (4 + Rnd * 9 + dy * 0.045) * _
                    (0.75 + 0.25 * Sin(frame * 0.055 + k + dy * 0.16))
                Line (x - lolo / 2, y)-(x + lolo / 2, y), _
                    _RGBA32(255, 205 - 45 * dy / H, 110, 165 * fall * sunVis)
            Next
        Next
    End If

    If moonVis > 0.01 Then
        For y = HORIZON To H - 1
            dy = y - HORIZON
            spread = 10 + dy * 0.28
            fall = 1 - dy / (H - HORIZON) * 0.80
            For k = 1 To 5
                drift = Sin(frame * 0.028 + dy * 0.07 + k * 1.9) * 9
                x = moonX + drift + (Rnd * 2 - 1) * spread * 0.45
                lola = (3 + Rnd * 7 + dy * 0.03) * _
                    (0.8 + 0.2 * Sin(frame * 0.045 + k))
                Line (x - lola / 2, y)-(x + lola / 2, y), _
                    _RGBA32(210, 228, 255, 130 * fall * moonVis)
            Next
        Next
    End If

    ' ================= SLOW WAVE STROKES =================
    For y = HORIZON + 5 To H - 1 Step 5
        dy = y - HORIZON
        For x = 0 To W - 1 Step 16
            If Rnd < 0.26 Then
                xx = (x + frame * (0.30 + dy * 0.002)) Mod W
                leng = 8 + Rnd * 22
                c = 105 + 55 * Rnd
                Line (xx, y)-(xx + leng, y), _
                    _RGBA32(c, c - 18, 140, 60 * (1 - d * 0.45))
            End If
        Next
    Next

    ' ================= CLOUDS =================
    For c = 1 To 9
        cx = ((c * 131 + frame * 0.18) Mod (W + 260)) - 130
        cy = 110 + (c * 37) Mod 220
        cw = 90 + (c * 23) Mod 150
        cr = 255 + (55 - 255) * d
        cg = 155 + (65 - 155) * d
        cb = 125 + (90 - 125) * d
        For i = 0 To cw Step 4
            hh = 6 + 10 * Sin(i / cw * 3.14159)
            Line (cx + i, cy)-(cx + i, cy - hh), _
                _RGBA32(cr, cg, cb, 20 * Sin(i / cw * 3.14159))
        Next
    Next

    ' ================= SAILBOAT SILHOUETTE =================
    bx = 720 + Sin(frame * 0.009) * 26
    by = HORIZON + 22 + Sin(frame * 0.035) * 2
    boatCol = _RGB32(10 + 5 * d, 9 + 5 * d, 20 + 8 * d)

    Line (bx - 46, by)-(bx + 44, by), boatCol
    Line (bx - 46, by)-(bx - 34, by + 12), boatCol
    Line (bx + 44, by)-(bx + 32, by + 12), boatCol
    Line (bx - 34, by + 12)-(bx + 32, by + 12), boatCol
    For hx = -34 To 32
        Line (bx + hx, by + 12)-(bx + hx, by + 13), boatCol
    Next
    Line (bx - 4, by)-(bx - 4, by - 96), boatCol

    For sy = by - 92 To by - 8
        pp = (by - 8 - sy) / 84
        Line (bx - 2, sy)-(bx + 58 * (1 - pp) + 8 * Sin(pp * 3.14159), sy), boatCol
    Next
    For sy = by - 80 To by - 10
        pp = (by - 10 - sy) / 70
        Line (bx - 6, sy)-(bx - 6 - 34 * (1 - pp), sy), boatCol
    Next
    For ry = by + 14 To by + 68 Step 3
        wob = Sin(frame * 0.07 + ry * 0.3) * 5
        rw = 24 * (1 - (ry - by) / 80)
        Line (bx - rw + wob, ry)-(bx + rw + wob, ry), _
            _RGBA32(8, 9, 22, 100 * (1 - d * 0.35))
    Next

    ' ================= FOREGROUND WAVE =================
    For x = 0 To W - 1
        yy = H - 52 + 11 * Sin(x / 58 + frame * 0.014) _
                   + 5 * Sin(x / 21 - frame * 0.020)
        Line (x, yy)-(x, H - 1), _RGB32(7, 6, 16)
    Next

    ' ================= HORIZON HAZE =================
    haze = (dusk + dawn) * (1 - d)
    Line (0, HORIZON)-(W - 1, HORIZON), _
        _RGBA32(255, 210, 150, 105 * haze)
    If moonVis > 0.01 Then
        Line (0, HORIZON)-(W - 1, HORIZON), _
            _RGBA32(190, 215, 255, 35 * moonVis)
    End If

    _Display
    frame = frame + 1
Loop Until _KeyHit = 27

System
