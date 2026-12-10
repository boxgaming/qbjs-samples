' ============================================================
'  THERMAL - mouse heat map
' ------------------------------------------------------------
'  Keep the mouse still: the spot keeps heating up and the
'  heat spreads to its neighbors. When the mouse leaves, the
'  area slowly cools down. Sparks rise from the hot areas.
'
'  [C] clear everything    [P] switch palette
' ============================================================
Option _Explicit

Const SW = 800, SH = 500       ' screen size
Const CELL = 5                 ' screen pixels per cell
Const GW = 160, GH = 100       ' simulation grid (SW/CELL x SH/CELL)
Const MAXP = 260               ' maximum number of sparks

Screen _NewImage(SW, SH, 32)
_Title "Thermal"

' ---- heat field (with a 1-cell border) -----------------------
Dim Shared heat(0 To GW + 1, 0 To GH + 1) As Single
Dim Shared nxt(0 To GW + 1, 0 To GH + 1) As Single

' ---- palettes ------------------------------------------------
Dim Shared pal(0 To 255) As _Unsigned Long
Dim Shared palR(0 To 255), palG(0 To 255), palB(0 To 255)
Dim Shared palette As Integer
BuildPalette 0

' ---- sparks ----------------------------------------------------
Dim Shared px(MAXP) As Single, py(MAXP) As Single
Dim Shared pvx(MAXP) As Single, pvy(MAXP) As Single
Dim Shared plife(MAXP) As Single, pmax(MAXP) As Single
Dim Shared pheat(MAXP) As Single, pphase(MAXP) As Single

Dim Shared field As Long
field = _NewImage(GW, GH, 32)

Dim mx As Single, my As Single, lastMx As Single, lastMy As Single
Dim smx As Single, smy As Single        ' smoothed cursor
Dim dwell As Single, inject As Single
Dim t As Single, k$
Dim x As Integer, y As Integer, i As Integer
Dim gx As Single, gy As Single, d2 As Single, h As Single
Dim temp As Single, hud$

smx = SW / 2: smy = SH / 2
Randomize Timer

Do
    While _MouseInput: Wend
    mx = _MouseX: my = _MouseY
    t = t + 1

    k$ = LCase$(InKey$)
    If k$ = "c" Then ClearField
    If k$ = "p" Then palette = (palette + 1) Mod 3: BuildPalette palette

    ' ---- how long the mouse has stayed still -------------------
    If Abs(mx - lastMx) + Abs(my - lastMy) < 3 Then
        dwell = dwell + 1
        If dwell > 400 Then dwell = 400
    Else
        dwell = dwell * 0.85
    End If
    lastMx = mx: lastMy = my

    ' smoothed cursor (the heat "brush" glides behind the mouse)
    smx = smx + (mx - smx) * 0.25
    smy = smy + (my - smy) * 0.25

    ' ---- inject heat with a gaussian brush --------------------
    ' the longer it stays still, the stronger and tighter it gets
    inject = 0.014 + (dwell / 400) ^ 1.5 * 0.03
    gx = smx / CELL + 1: gy = smy / CELL + 1
    Dim rad As Integer, sig2 As Single
    rad = 6
    sig2 = 2 * (2.6 - (dwell / 400) * 1.0) ^ 2
    For y = Int(gy) - rad To Int(gy) + rad
        If y >= 1 And y <= GH Then
            For x = Int(gx) - rad To Int(gx) + rad
                If x >= 1 And x <= GW Then
                    d2 = (x - gx) ^ 2 + (y - gy) ^ 2
                    heat(x, y) = heat(x, y) + inject * Exp(-d2 / sig2)
                End If
            Next x
        End If
    Next y

    Simulate
    RenderField
    _PutImage (0, 0)-(SW - 1, SH - 1), field, 0, (0, 0)-(GW - 1, GH - 1), _Smooth

    Scanlines t
    UpdateSparks gx, gy
    DrawCursor smx, smy, dwell, t

    ' ---- temperature readout --------------------------------
    h = heat(Int(gx), Int(gy))
    temp = 21 + h * 64
    hud$ = LTrim$(Str$(Int(temp * 10) / 10))
    If InStr(hud$, ".") = 0 Then hud$ = hud$ + ".0"
    Color _RGBA32(255, 255, 255, 200), _RGBA32(0, 0, 0, 0)
    _PrintString (14, 12), "THERMAL"
    Color _RGBA32(255, 255, 255, 120)
    _PrintString (14, SH - 26), "[C] clear   [P] palette"
    Color pal(HeatIndex(h))
    _PrintString (SW - 110, 12), hud$ + " C"

    _Display
    _Limit 40
Loop

' ==============================================================
'  Diffusion + convection + cooling
' ==============================================================
Sub Simulate
    Dim x As Integer, y As Integer
    Dim c As Single, lap As Single, v As Single
    For y = 1 To GH
        For x = 1 To GW
            c = heat(x, y)
            ' laplacian with diagonal neighbors (rounder diffusion)
            lap = (heat(x - 1, y) + heat(x + 1, y) + heat(x, y - 1) + heat(x, y + 1)) * 0.2 _
                + (heat(x - 1, y - 1) + heat(x + 1, y - 1) + heat(x - 1, y + 1) + heat(x + 1, y + 1)) * 0.05 _
                - c
            v = c + lap * 0.22
            ' heat rises slightly (convection)
            v = v + (heat(x, y + 1) - c) * 0.035
            ' slow cooling: proportional + a small constant
            v = v * 0.9968 - 0.00015
            If v < 0 Then v = 0
            If v > 4 Then v = 4
            nxt(x, y) = v
        Next x
    Next y
    For y = 1 To GH
        For x = 1 To GW
            heat(x, y) = nxt(x, y)
        Next x
    Next y
End Sub

Function HeatIndex% (h As Single)
    ' soft saturation: never "blows out" all at once
    Dim t As Single
    t = 1 - Exp(-h * 1.6)
    HeatIndex = Int(t * 255)
End Function

Sub RenderField
    Dim x As Integer, y As Integer
    _Dest field
    For y = 1 To GH
        For x = 1 To GW
            PSet (x - 1, y - 1), pal(HeatIndex(heat(x, y)))
        Next x
    Next y
    _Dest 0
End Sub

Sub ClearField
    Dim x As Integer, y As Integer
    For y = 0 To GH + 1
        For x = 0 To GW + 1
            heat(x, y) = 0
        Next x
    Next y
End Sub

' ==============================================================
'  Palettes (multi-stop gradients)
' ==============================================================
Sub BuildPalette (which As Integer)
    Dim stops$
    Select Case which
        Case 0 ' "iron" - classic thermal camera
            stops$ = "0,4,6,18;0.12,30,10,70;0.3,120,16,110;0.48,210,40,70;0.64,245,110,20;0.8,255,190,40;0.92,255,240,140;1,255,255,255"
        Case 1 ' "ocean -> lava"
            stops$ = "0,2,8,20;0.15,8,40,90;0.32,10,120,150;0.5,60,200,140;0.66,230,220,60;0.82,255,120,30;0.94,255,50,60;1,255,230,230"
        Case Else ' "aurora"
            stops$ = "0,6,4,16;0.18,20,30,90;0.36,40,110,200;0.54,60,220,200;0.7,170,255,120;0.86,255,230,120;1,255,255,255"
    End Select

    Dim n As Integer, sp(20) As Single, sr(20) As Single, sg(20) As Single, sb(20) As Single
    Dim s$, p As Integer, q As Integer, part$
    s$ = stops$ + ";"
    n = 0
    Do
        p = InStr(s$, ";")
        If p = 0 Then Exit Do
        part$ = Left$(s$, p - 1)
        s$ = Mid$(s$, p + 1)
        If part$ <> "" Then
            q = InStr(part$, ","): sp(n) = Val(Left$(part$, q - 1)): part$ = Mid$(part$, q + 1)
            q = InStr(part$, ","): sr(n) = Val(Left$(part$, q - 1)): part$ = Mid$(part$, q + 1)
            q = InStr(part$, ","): sg(n) = Val(Left$(part$, q - 1)): part$ = Mid$(part$, q + 1)
            sb(n) = Val(part$)
            n = n + 1
        End If
    Loop

    Dim i As Integer, j As Integer, f As Single, u As Single
    For i = 0 To 255
        f = i / 255
        j = 0
        Do While j < n - 2 And f > sp(j + 1)
            j = j + 1
        Loop
        u = (f - sp(j)) / (sp(j + 1) - sp(j))
        If u < 0 Then u = 0
        If u > 1 Then u = 1
        u = u * u * (3 - 2 * u) ' smoothstep between stops
        palR(i) = sr(j) + (sr(j + 1) - sr(j)) * u
        palG(i) = sg(j) + (sg(j + 1) - sg(j)) * u
        palB(i) = sb(j) + (sb(j + 1) - sb(j)) * u
        pal(i) = _RGB32(palR(i), palG(i), palB(i))
    Next i
End Sub

' ==============================================================
'  Visual effects
' ==============================================================
Sub Scanlines (t As Single)
    ' thin scanlines and a bright band that slowly scrolls down
    Dim y As Integer, band As Single
    For y = 0 To SH - 1 Step 3
        Line (0, y)-(SW - 1, y), _RGBA32(0, 0, 0, 38)
    Next y
    band = (t * 1.2) Mod (SH + 120) - 60
    For y = -30 To 30 Step 2
        Line (0, band + y)-(SW - 1, band + y + 1), _RGBA32(255, 255, 255, 6 - Abs(y) / 6)
    Next y
End Sub

Sub UpdateSparks (cgx As Single, cgy As Single)
    Dim i As Integer, tries As Integer, x As Integer, y As Integer
    Dim h As Single, a As Single, r As Single, idx As Integer

    ' spawn sparks in hot areas
    For tries = 1 To 70
        If tries <= 50 Then
            x = Int(cgx + (Rnd - 0.5) * 24): y = Int(cgy + (Rnd - 0.5) * 24)
            If x < 1 Then x = 1
            If x > GW Then x = GW
            If y < 1 Then y = 1
            If y > GH Then y = GH
        Else
            x = Int(Rnd * GW) + 1: y = Int(Rnd * GH) + 1
        End If
        h = heat(x, y)
        If h > 0.3 And Rnd < (h - 0.3) * 0.35 Then
            For i = 0 To MAXP
                If plife(i) <= 0 Then
                    px(i) = (x - 1 + Rnd) * CELL
                    py(i) = (y - 1 + Rnd) * CELL
                    pvx(i) = (Rnd - 0.5) * 0.4
                    pvy(i) = -(0.3 + Rnd * 0.8 + h * 0.2)
                    pmax(i) = 60 + Rnd * 90
                    plife(i) = pmax(i)
                    pheat(i) = h
                    pphase(i) = Rnd * 6.283
                    Exit For
                End If
            Next i
        End If
    Next tries

    ' move, cool down and glow
    For i = 0 To MAXP
        If plife(i) > 0 Then
            pphase(i) = pphase(i) + 0.08
            px(i) = px(i) + pvx(i) + Sin(pphase(i)) * 0.35
            py(i) = py(i) + pvy(i)
            pvy(i) = pvy(i) * 0.995
            plife(i) = plife(i) - 1
            a = plife(i) / pmax(i)
            idx = HeatIndex(pheat(i) * (0.4 + a * 0.6))
            r = 1 + a * 2
            Circle (px(i), py(i)), r + 3, _RGBA32(palR(idx), palG(idx), palB(idx), 30 * a)
            Circle (px(i), py(i)), r + 1.5, _RGBA32(palR(idx), palG(idx), palB(idx), 70 * a)
            Line (px(i) - r / 2, py(i) - r / 2)-(px(i) + r / 2, py(i) + r / 2), _RGBA32(255, 255, 255 * a, 220 * a), BF
        End If
    Next i
End Sub

Sub DrawCursor (cx As Single, cy As Single, dwell As Single, t As Single)
    ' "breathing" ring that tightens as the mouse stays still
    Dim r As Single, k As Single, a As Integer, i As Integer
    k = dwell / 400
    r = 26 - k * 12 + Sin(t * 0.08) * 2
    Circle (cx, cy), r, _RGBA32(255, 255, 255, 60 + k * 120)
    Circle (cx, cy), r + 1, _RGBA32(255, 255, 255, 25 + k * 40)
    ' rotating crosshair ticks
    For i = 0 To 3
        Dim ang As Single
        ang = t * 0.02 + i * 1.5708
        Line (cx + Cos(ang) * (r + 4), cy + Sin(ang) * (r + 4))-(cx + Cos(ang) * (r + 10), cy + Sin(ang) * (r + 10)), _RGBA32(255, 255, 255, 90 + k * 120)
    Next i
    ' "charge" ring showing how long the mouse has been still
    For a = 0 To Int(k * 60)
        PSet (cx + Cos(a / 60 * 6.283 - 1.5708) * (r + 16), cy + Sin(a / 60 * 6.283 - 1.5708) * (r + 16)), _RGBA32(255, 200, 120, 160)
    Next a
End Sub