// Gym Barbells - Dear Data
// Each barbell is one week of training. Each plate is one gym session.
//
//   Position on bar = day of the week (Mon on the left, Sun on the right)
//   Plate size      = how long the session was
//   Plate colour    = mood
//   Brightness      = time of day (bright = morning, dark = late night)
//   Text on plate   = workout type (top), minutes (left/right), add-on (bottom)
//   Coloured band   = add-on (white = abs, orange = boxing)
//
// Controls:
//   W / S            = tilt the rack up / down
//   A / D            = turn the rack left / right
//   Q / E            = spin anti-clockwise / clockwise
//   Arrow keys       = move the rack around the screen
//   Mouse wheel, +/- = zoom in / out
//   R or the button  = glide back to the normal view
//   Click a date, 1-9 = choose which week is shown in the panel
//   Esc              = close the sketch
//
// The window can be stretched by dragging its edges, or made as big as the
// screen with its maximise button. Everything resizes to fit.
// The data lives in data/gym.csv. Add a new row there after each session.
 
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.Locale;
 
//  Settings you can change 
boolean startFullScreen = false;   // true = open in full screen (Esc closes it)
int plannedWeeks = 9;         // how many bars to draw. Bars with no sessions stay empty
                              // until you add that week's rows to gym.csv
float barRadius = 5;
float daySpacing = 66;        // gap between Mon, Tue, Wed ... along the bar
float weekSpacing = 82;       // gap between the bars
float plateThickness = 14;
float minPlate = 18;          // plate radius for a 45 minute session
float maxPlate = 36;          // plate radius for a 95 minute session
int sides = 48;               // how smooth the round shapes are
float panelWidth = 290;       // width of the key on the right
float textScale = 0;          // size of the text and key: 0 = grows with the window,
                              // or pick a fixed size, e.g. 1.5 = one and a half times
 
float rotateSpeed = 0.03;     // how fast WASD / QE rotate
float moveSpeed = 6;          // how fast the arrow keys move the rack
 
//  What each label looks like 
// Dark, painted cast-iron style colours
String[] moods     = {"Tired",   "Content", "Angry",   "Motivated", "Anxious"};
color[]  moodCols  = {#2B4562,   #2E5E3A,   #7A1F1B,   #9A7420,     #4E3566};
 
String[] types     = {"Push", "Pull", "Legs", "Full Body"};
 
String[] addons    = {"Abs",   "Boxing"};
color[]  addonCols = {#E6E6E6, #E07A28};
 
String[] times     = {"Morning", "Midday", "Afternoon", "Evening", "Night", "Late night"};
float[]  timeLight = {1.0,       0.92,     0.84,        0.74,      0.64,    0.55};
 
String[] dayNames  = {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"};
 
//  View (changed by the keys) 
float startTurn = -0.4;
float startTilt = -0.15;
float turn = startTurn;       // A / D
float tilt = startTilt;       // W / S
float spin = 0;               // Q / E
float panX = 0;               // arrow keys
float panY = 0;
float zoom = 1;               // + / -
 
boolean resetting = false;    // true while the rack is gliding back to normal
 
// Button size
float buttonW = 112;
float buttonH = 30;
 
boolean[] keyHeld = new boolean[128];
boolean upHeld, downHeld, leftHeld, rightHeld;
 
// Data 
ArrayList<Session> sessions = new ArrayList<Session>();
int numWeeks = 0;
String[] weekLabels;
int[] weekTotals;
int[] weekCounts;
int selectedWeek = 0;
int lastDataWeek = 0;
String dateRange = "";
 
// Screen positions of the labels (worked out each frame)
float[] weekLabelX, weekLabelY, totalLabelX, totalLabelY;
float[] dayLabelX = new float[7];
float[] dayLabelY = new float[7];
 
PFont uiFont;
PFont plateFont;
 
// Picks the window size: full screen, or a window that fits your screen
// (leaving room for the taskbar and title bar)
void settings() {
  if (startFullScreen) {
    fullScreen(P3D);
  } else {
    size(normalW(), normalH(), P3D);
  }
  // One sketch pixel = one screen pixel. Without this, newer versions of
  // Processing draw everything at double size on high-resolution screens.
  pixelDensity(1);
}
 
int normalW() {
  return (int) (displayWidth * 0.85);
}
 
int normalH() {
  return (int) (displayHeight * 0.8);
}
 
void setup() {
  // Lets you drag the window's edges or maximise it (Processing opens it in the middle of the screen)
  if (!startFullScreen) surface.setResizable(true);
  uiFont = createFont("SansSerif", 32);   // made big so it stays sharp when scaled up
  plateFont = createFont("SansSerif.bold", 48);
  loadData();
  selectedWeek = lastDataWeek;    // start on the most recent week with sessions
}
 
void draw() {
  background(52, 52, 55);
 
  if (numWeeks == 0) {
    textFont(uiFont);
    fill(255);
    text("No sessions found in data/gym.csv", 20, 30);
    return;
  }
 
  if (!focused) clearKeys();      // stop rotating if the window loses focus
  updateUiScale();
  updateView();
 
  // 1. The 3D rack
  setupLights();
  noStroke();
  pushMatrix();
  applyRackTransform();
  for (int w = 0; w < numWeeks; w++) {
    drawBar(w);
  }
  for (Session s : sessions) {
    drawPlate(s);
  }
  findLabelPositions();
  popMatrix();
 
  // 2. Flat 2D layer on top: labels, title, key and week details
  noLights();
  hint(DISABLE_DEPTH_TEST);
  textFont(uiFont);
  pushMatrix();
  scale(ui);                      // makes the text, key and buttons bigger in a big window
  drawRackLabels();
  drawTitle();
  drawControls();
  drawButtons();
  drawKey();
  drawWeekPanel();
  popMatrix();
  hint(ENABLE_DEPTH_TEST);
}
 

// Loading the data

 
class Session {
  LocalDate date;
  LocalDate monday;   // the Monday of that week
  int week;           // 0 = first week, 1 = second week ...
  int dayIndex;       // 0 = Mon ... 6 = Sun
  String type, addon, time, mood;
  int minutes;
}
 
void loadData() {
  Table table = loadTable("gym.csv", "header");
  // Accepts 06/10/26, 6/10/26 and 06/10/2026 (Excel sometimes changes the year to 4 digits)
  DateTimeFormatter inFormat = DateTimeFormatter.ofPattern("d/M/[yyyy][yy]");
  LocalDate firstMonday = null;
  LocalDate firstDate = null;
  LocalDate lastDate = null;
 
  for (TableRow row : table.rows()) {
    if (cell(row, 0).length() == 0) continue;   // skip empty lines
 
    // Columns by position: 0 date, 1 type, 2 addon, 3 minutes, 4 time, 5 mood
    Session s = new Session();
    try {
      s.date    = LocalDate.parse(cell(row, 0), inFormat);
      s.minutes = Integer.parseInt(cell(row, 3));
    }
    catch (Exception e) {
      println("Skipping a line in gym.csv that isn't a session: " + cell(row, 0));
      continue;
    }
    s.type    = cell(row, 1);
    s.addon   = cell(row, 2);
    s.time    = cell(row, 4);
    s.mood    = cell(row, 5);
 
    s.dayIndex = s.date.getDayOfWeek().getValue() - 1;
    s.monday = s.date.minusDays(s.dayIndex);
 
    if (firstMonday == null || s.monday.isBefore(firstMonday)) firstMonday = s.monday;
    if (firstDate == null || s.date.isBefore(firstDate)) firstDate = s.date;
    if (lastDate == null || s.date.isAfter(lastDate)) lastDate = s.date;
 
    // Warn about typos in the CSV (shown in the console)
    if (indexOf(moods, s.mood) < 0) println("Unknown mood in gym.csv: " + s.mood);
    if (indexOf(types, s.type) < 0) println("Unknown type in gym.csv: " + s.type);
    if (indexOf(times, s.time) < 0) println("Unknown time in gym.csv: " + s.time);
    if (s.addon.length() > 0 && indexOf(addons, s.addon) < 0) println("Unknown add-on in gym.csv: " + s.addon);
 
    sessions.add(s);
  }
 
  if (sessions.size() == 0) return;
 
  // Work out which week each session belongs to
  for (Session s : sessions) {
    s.week = (int) (ChronoUnit.DAYS.between(firstMonday, s.monday) / 7);
    lastDataWeek = max(lastDataWeek, s.week);
  }
  // Draw at least plannedWeeks bars, more if the data goes further
  numWeeks = max(lastDataWeek + 1, plannedWeeks);
 
  weekLabels = new String[numWeeks];
  weekTotals = new int[numWeeks];
  weekCounts = new int[numWeeks];
  weekLabelX = new float[numWeeks];
  weekLabelY = new float[numWeeks];
  totalLabelX = new float[numWeeks];
  totalLabelY = new float[numWeeks];
 
  DateTimeFormatter labelFormat = DateTimeFormatter.ofPattern("d MMM", Locale.ENGLISH);
  for (int w = 0; w < numWeeks; w++) {
    weekLabels[w] = firstMonday.plusWeeks(w).format(labelFormat);
  }
  for (Session s : sessions) {
    weekTotals[s.week] += s.minutes;
    weekCounts[s.week]++;
  }
 
  dateRange = firstDate.format(labelFormat) + " to " + lastDate.format(DateTimeFormatter.ofPattern("d MMM yyyy", Locale.ENGLISH));
}
 
// Reads one cell as text, with spaces trimmed (an empty cell becomes "")
String cell(TableRow row, int column) {
  if (column >= row.getColumnCount()) return "";
  String value = row.getString(column);
  if (value == null) return "";
  return value.replace("﻿", "").trim();   // also removes the hidden character Excel/Notepad can add
}
 
// Finds a label in a list, ignoring capital letters. Returns -1 if it isn't there.
int indexOf(String[] list, String value) {
  for (int i = 0; i < list.length; i++) {
    if (list[i].equalsIgnoreCase(value)) return i;
  }
  return -1;
}
 

// Turning labels into colours and sizes

 
color plateColour(Session s) {
  int m = indexOf(moods, s.mood);
  color c = (m >= 0) ? moodCols[m] : color(80);
  int t = indexOf(times, s.time);
  float b = (t >= 0) ? timeLight[t] : 0.8;
  return color(red(c) * b, green(c) * b, blue(c) * b);
}
 
color darker(color c, float amount) {
  return color(red(c) * amount, green(c) * amount, blue(c) * amount);
}
 
float plateRadius(int minutes) {
  // sqrt keeps the plate sizes fair: double the minutes is not double the size
  return map(sqrt(minutes), sqrt(45), sqrt(95), minPlate, maxPlate);
}
 
float dayX(int dayIndex) {
  return (dayIndex - 3) * daySpacing;    // Thursday sits in the middle of the bar
}
 
float weekY(int week) {
  return (week - (numWeeks - 1) / 2.0) * weekSpacing;
}
 
float shaftEnd() {
  return 3 * daySpacing + 32;            // where the collars sit
}
 
float sleeveEnd() {
  return shaftEnd() + 60;                // the very end of the bar
}
 

// Keyboard controls

 
void keyPressed() {
  if (key == CODED) {
    if (keyCode == UP)    upHeld = true;
    if (keyCode == DOWN)  downHeld = true;
    if (keyCode == LEFT)  leftHeld = true;
    if (keyCode == RIGHT) rightHeld = true;
    return;
  }
 
  char k = Character.toLowerCase(key);
  if (k < 128) keyHeld[k] = true;
 
  if (k == 'r') resetView();
  if (k == '+' || k == '=') zoomBy(1.1);
  if (k == '-' || k == '_') zoomBy(1 / 1.1);
  if (k >= '1' && k <= '9') {
    int w = k - '1';
    if (w < numWeeks) selectedWeek = w;
  }
}
 
void keyReleased() {
  if (key == CODED) {
    if (keyCode == UP)    upHeld = false;
    if (keyCode == DOWN)  downHeld = false;
    if (keyCode == LEFT)  leftHeld = false;
    if (keyCode == RIGHT) rightHeld = false;
    return;
  }
  char k = Character.toLowerCase(key);
  if (k < 128) keyHeld[k] = false;
}
 
// Mouse wheel zooms: scroll up to zoom in, down to zoom out
void mouseWheel(MouseEvent event) {
  if (event.getCount() < 0) zoomBy(1.1);
  if (event.getCount() > 0) zoomBy(1 / 1.1);
}
 
void zoomBy(float amount) {
  zoom = constrain(zoom * amount, 0.3, 5);
}
 
// Clicking the button resets the view; clicking a week's date (or its total) chooses that week
void mouseClicked() {
  if (overButton(resetX())) {
    resetView();
    return;
  }
  for (int w = 0; w < numWeeks; w++) {
    float dLeft  = dist(mouseX, mouseY, weekLabelX[w] - 22 * ui, weekLabelY[w]);
    float dRight = dist(mouseX, mouseY, totalLabelX[w] + 22 * ui, totalLabelY[w]);
    if (dLeft < 28 * ui || dRight < 28 * ui) {
      selectedWeek = w;
      return;
    }
  }
}
 
// Runs every frame: the front of the rack moves the way you press
void updateView() {
  // Pressing any movement key stops a reset half-way
  if (keyHeld['w'] || keyHeld['a'] || keyHeld['s'] || keyHeld['d'] || keyHeld['q'] || keyHeld['e']
      || upHeld || downHeld || leftHeld || rightHeld) {
    resetting = false;
  }
 
  // Glide back to the normal view a little more each frame
  if (resetting) {
    float speed = 0.15;
    turn = lerp(turn, startTurn, speed);
    tilt = lerp(tilt, startTilt, speed);
    spin = lerp(spin, 0, speed);
    panX = lerp(panX, 0, speed);
    panY = lerp(panY, 0, speed);
    zoom = lerp(zoom, 1, speed);
 
    // Close enough: snap exactly into place and stop
    if (abs(turn - startTurn) < 0.002 && abs(tilt - startTilt) < 0.002 && abs(spin) < 0.002
        && abs(panX) < 0.5 && abs(panY) < 0.5 && abs(zoom - 1) < 0.002) {
      turn = startTurn;
      tilt = startTilt;
      spin = 0;
      panX = 0;
      panY = 0;
      zoom = 1;
      resetting = false;
    }
  }
 
  if (keyHeld['a']) turn -= rotateSpeed;
  if (keyHeld['d']) turn += rotateSpeed;
  if (keyHeld['w']) tilt += rotateSpeed;
  if (keyHeld['s']) tilt -= rotateSpeed;
  if (keyHeld['q']) spin -= rotateSpeed;
  if (keyHeld['e']) spin += rotateSpeed;
  if (leftHeld)  panX -= moveSpeed;
  if (rightHeld) panX += moveSpeed;
  if (upHeld)    panY -= moveSpeed;
  if (downHeld)  panY += moveSpeed;
}
 
// Returns the rack to its normal position (used by the R key and the button)
void resetView() {
  // Take the shortest way round, so it never spins several full turns
  turn = startTurn + shortestAngle(turn - startTurn);
  tilt = startTilt + shortestAngle(tilt - startTilt);
  spin = shortestAngle(spin);
  resetting = true;
}
 
// Turns any angle into the same direction between -PI and PI
float shortestAngle(float a) {
  return atan2(sin(a), cos(a));
}
 
void clearKeys() {
  for (int i = 0; i < keyHeld.length; i++) keyHeld[i] = false;
  upHeld = downHeld = leftHeld = rightHeld = false;
}
 

// Drawing the rack

 
void setupLights() {
  ambientLight(95, 95, 100);
  lightSpecular(170, 170, 170);
  directionalLight(200, 195, 185, -0.3, 0.6, -1);   // main light, from the top right
  lightSpecular(0, 0, 0);
  directionalLight(55, 60, 75, 0.7, -0.2, -0.6);    // soft fill light from the left
}
 
void applyRackTransform() {
  // Shrink or grow the rack so it fits the window
  float rackW = 2 * (sleeveEnd() + 120);   // extra room for the labels and perspective
  float rackH = (numWeeks - 1) * weekSpacing + 2 * maxPlate + 50;
  float fit = min((width - panelWidth * ui - 40) / rackW, (height - 110 * ui) / rackH);
 
  translate((width - panelWidth * ui) / 2 - 15 + panX, height / 2 + 15 * ui + panY, 0);
  scale(fit * zoom);
  rotateZ(spin);    // Q / E
  rotateX(tilt);    // W / S
  rotateY(turn);    // A / D
}
 
void drawBar(int w) {
  pushMatrix();
  translate(0, weekY(w), 0);
  rotateZ(-HALF_PI);   // lay the cylinders flat along the bar
 
  // Polished steel
  specular(220);
  shininess(14);
  if (w == selectedWeek) {
    fill(155);
  } else {
    fill(100);
  }
  float shaft = shaftEnd();
  float sleeve = sleeveEnd() - shaftEnd();
 
  // Shaft (the thin middle part)
  drawCylinder(barRadius, shaft * 2, sides);
 
  // Collars and sleeves at each end
  for (int side = -1; side <= 1; side += 2) {
    pushMatrix();
    translate(0, side * shaft, 0);
    drawCylinder(barRadius * 2.4, 8, sides);                  // collar
    translate(0, side * (sleeve / 2 + 4), 0);
    drawCylinder(barRadius * 1.6, sleeve, sides);             // sleeve
    popMatrix();
  }
  popMatrix();
}
 
void drawPlate(Session s) {
  float r = plateRadius(s.minutes);
  float t = plateThickness;
  float hole = barRadius + 1.2;
  float hubR = max(r * 0.27, hole + 3);
  float rimIn = r * 0.84;
  color c = plateColour(s);
 
  pushMatrix();
  translate(dayX(s.dayIndex), weekY(s.week), 0);
  rotateZ(-HALF_PI);   // plate faces along the bar
 
  // Matte painted iron
  specular(35);
  shininess(4);
 
  // Raised outer rim
  fill(c);
  drawTube(rimIn, r, t, sides);
 
  // Recessed middle (a bit darker, like the shadowed part of a real plate)
  fill(darker(c, 0.78));
  drawTube(hubR, rimIn, t * 0.5, sides);
 
  // Raised hub around the hole
  fill(c);
  drawTube(hole, hubR, t * 1.15, sides);
 
  // Four raised ribs in an X shape
  float ribLength = rimIn - hubR;
  for (int i = 0; i < 4; i++) {
    pushMatrix();
    rotateY(QUARTER_PI + i * HALF_PI);
    translate(hubR + ribLength / 2, 0, 0);
    box(ribLength + 1, t * 0.8, r * 0.09);
    popMatrix();
  }
 
  // Add-on: coloured band around the outside edge
  int a = indexOf(addons, s.addon);
  if (a >= 0) {
    fill(addonCols[a]);
    specular(60);
    drawTube(r - 0.5, r + 1.4, t * 0.32, sides);
  }
 
  // Lettering on both faces
  drawPlateText(s, r, hubR, rimIn, t * 0.25 + 0.4, 1);
  drawPlateText(s, r, hubR, rimIn, t * 0.25 + 0.4, -1);
 
  popMatrix();
}
 
// Writes the workout, minutes and add-on on one face of a plate,
// like "BARBELL / 20 KGS / 44 LBS / STANDARD" on a real one.
void drawPlateText(Session s, float r, float hubR, float rimIn, float faceY, int face) {
  float mid = (hubR + rimIn) / 2;          // halfway across the recessed part
  float maxW = mid * 1.05;                 // widest the text can be between two ribs
  float size = (rimIn - hubR) * 0.42;
 
  pushMatrix();
  translate(0, face * faceY, 0);
  // Turn the text so it lies flat on the face and reads the right way up
  if (face == 1) {
    rotateX(-HALF_PI);
  } else {
    rotateX(HALF_PI);
  }
  rotateZ(HALF_PI);
 
  textFont(plateFont);
  textAlign(CENTER, CENTER);
  specular(0);
  fill(120, 118, 110);
  emissive(110, 108, 100);   // keeps the letters bright whatever the lighting
 
  fittedText(s.type.toUpperCase(), 0, -mid, size, maxW);
  fittedText(str(s.minutes), -mid, 0, size, maxW * 0.8);
  fittedText("MIN", mid, 0, size * 0.8, maxW * 0.8);
  if (s.addon.length() > 0) {
    fittedText(s.addon.toUpperCase(), 0, mid, size * 0.85, maxW);
  }
 
  emissive(0);
  popMatrix();
}
 
// Draws text, shrinking it if it is wider than maxW
void fittedText(String words, float x, float y, float size, float maxW) {
  textSize(size);
  float w = textWidth(words);
  if (w > maxW) textSize(size * maxW / w);
  text(words, x, y);
}
 
// Works out where each label should go on the screen, so it follows the rack
void findLabelPositions() {
  float labelGap = sleeveEnd() + 28;
  for (int w = 0; w < numWeeks; w++) {
    weekLabelX[w]  = screenX(-labelGap, weekY(w), 0);
    weekLabelY[w]  = screenY(-labelGap, weekY(w), 0);
    totalLabelX[w] = screenX(labelGap, weekY(w), 0);
    totalLabelY[w] = screenY(labelGap, weekY(w), 0);
  }
  float topY = weekY(0) - maxPlate - 14;
  for (int d = 0; d < 7; d++) {
    dayLabelX[d] = screenX(dayX(d), topY, 0);
    dayLabelY[d] = screenY(dayX(d), topY, 0);
  }
}
 
// Text and key size 
 
float ui = 1;   // how much the text, key and buttons are scaled up
 
void updateUiScale() {
  if (textScale > 0) {
    ui = textScale;
  } else {
    ui = constrain(min(width / 1000.0, height / 620.0), 1, 2.5);   // grows with the window
  }
}
 
// The window size and mouse position measured in "key units" (before scaling)
float uiW() {
  return width / ui;
}
 
float uiH() {
  return height / ui;
}
 
float uiMouseX() {
  return mouseX / ui;
}
 
float uiMouseY() {
  return mouseY / ui;
}
 
void drawRackLabels() {
  textSize(13);
  fill(185);
  textAlign(CENTER, BOTTOM);
  for (int d = 0; d < 7; d++) {
    text(dayNames[d], dayLabelX[d] / ui, dayLabelY[d] / ui);
  }
  for (int w = 0; w < numWeeks; w++) {
    if (w == selectedWeek) {
      fill(255);
    } else {
      fill(165);
    }
    textAlign(RIGHT, CENTER);
    text(weekLabels[w], weekLabelX[w] / ui, weekLabelY[w] / ui);
    textAlign(LEFT, CENTER);
    if (weekCounts[w] > 0) {
      text(weekTotals[w] + " min", totalLabelX[w] / ui, totalLabelY[w] / ui);
    } else {
      text("-", totalLabelX[w] / ui, totalLabelY[w] / ui);
    }
  }
}
 

// Flat 2D panel: title, key and the selected week

 
float titleRight = 0;   // where the title ends, so the button can avoid it
 
void drawTitle() {
  fill(255);
  textAlign(LEFT, TOP);
  textSize(17);
  String title = "Gym sessions, " + dateRange;
  text(title, 20, 14);
  titleRight = 20 + textWidth(title);
  fill(175);
  textSize(12);
  text("Each bar is one week. Each plate is one session.", 20, 38);
}
 
void drawControls() {
  fill(165);
  textAlign(LEFT, BOTTOM);
  textSize(12);
  String line1 = "W/S tilt   A/D turn   Q/E spin   Arrow keys move   Mouse wheel or +/- zoom";
  String line2 = "R reset   Click a date or 1-9: choose week   Esc close";
  float room = uiW() - panelWidth - 40;
  if (textWidth(line1 + "   " + line2) < room) {
    text(line1 + "   " + line2, 20, uiH() - 12);    // fits on one line
  } else {
    text(line1, 20, uiH() - 28);                     // split over two lines
    text(line2, 20, uiH() - 12);
  }
}
 
//Buttons (top right of the rack area)
 
float resetX() {
  return uiW() - panelWidth - buttonW - 16;
}
 
float buttonY() {
  if (resetX() < titleRight + 16) {
    return 60;    // window too narrow: move the button below the title
  }
  return 14;
}
 
boolean overButton(float x) {
  return uiMouseX() > x && uiMouseX() < x + buttonW
      && uiMouseY() > buttonY() && uiMouseY() < buttonY() + buttonH;
}
 
void drawButtons() {
  drawButton(resetX(), "Reset view");
 
  if (overButton(resetX())) {
    cursor(HAND);
  } else {
    cursor(ARROW);
  }
}
 
void drawButton(float x, String label) {
  if (overButton(x)) {
    fill(95, 95, 100);
  } else {
    fill(70, 70, 75);
  }
  stroke(130);
  strokeWeight(1);
  rect(x, buttonY(), buttonW, buttonH, 6);
  noStroke();
 
  fill(240);
  textAlign(CENTER, CENTER);
  textSize(13);
  text(label, x + buttonW / 2, buttonY() + buttonH / 2 - 1);
}
 
void drawKey() {
  float x1 = uiW() - panelWidth + 10;
  float x2 = x1 + 140;
  float y = 14;
 
  // Panel background
  fill(36, 36, 39);
  rect(uiW() - panelWidth, 0, panelWidth, uiH());
 
  fill(255);
  textAlign(LEFT, TOP);
  textSize(14);
  text("KEY", x1, y);
  textSize(12);
 
  // Moods
  fill(175);
  text("Colour = mood", x1, y + 26);
  for (int i = 0; i < moods.length; i++) {
    float ry = y + 46 + i * 18;
    fill(moodCols[i]);
    rect(x1, ry + 2, 12, 12);
    fill(225);
    text(moods[i], x1 + 19, ry);
  }
 
  // Add-ons
  fill(175);
  text("Band = add-on", x2, y + 26);
  for (int i = 0; i < addons.length; i++) {
    float ry = y + 46 + i * 18;
    noFill();
    stroke(addonCols[i]);
    strokeWeight(3);
    ellipse(x2 + 6, ry + 8, 11, 11);
    noStroke();
    fill(225);
    text(addons[i], x2 + 19, ry);
  }
 
  // Time of day
  fill(175);
  text("Brightness = time", x2, y + 88);
  color sample = moodCols[3];
  for (int i = 0; i < times.length; i++) {
    fill(darker(sample, timeLight[i]));
    rect(x2 + i * 20, y + 106, 17, 14);
  }
  fill(200);
  textSize(10);
  text("morning", x2, y + 123);
  textAlign(RIGHT, TOP);
  text("late night", x2 + 6 * 20 - 3, y + 123);
  textAlign(LEFT, TOP);
  textSize(12);
 
  // Plate face
  y = 160;
  fill(175);
  text("Plate face", x1, y);
  drawPlateKey(x1 + 68, y + 70, 48);
 
  // Size (drawn like a plate seen from the side)
  fill(175);
  text("Size = minutes", x2, y);
  float centreY = y + 70;
  int[] examples = {50, 70, 90};
  for (int i = 0; i < examples.length; i++) {
    float r = plateRadius(examples[i]);
    float px = x2 + 4 + i * 44;
    fill(150);
    rect(px, centreY - r, 9, r * 2);
    fill(225);
    text(examples[i] + "m", px + 13, centreY - 7);
  }
}
 
// A flat drawing of one plate face for the key
void drawPlateKey(float cx, float cy, float r) {
  fill(moodCols[1]);
  ellipse(cx, cy, r * 2, r * 2);
  fill(darker(moodCols[1], 0.7));
  ellipse(cx, cy, r * 1.68, r * 1.68);
  stroke(moodCols[1]);
  strokeWeight(4);
  for (int i = 0; i < 4; i++) {
    float a = QUARTER_PI + i * HALF_PI;
    line(cx + cos(a) * r * 0.27, cy + sin(a) * r * 0.27, cx + cos(a) * r * 0.84, cy + sin(a) * r * 0.84);
  }
  noStroke();
  fill(moodCols[1]);
  ellipse(cx, cy, r * 0.54, r * 0.54);
  fill(52, 52, 55);
  ellipse(cx, cy, r * 0.25, r * 0.25);
 
  fill(235);
  textAlign(CENTER, CENTER);
  textSize(10);
  text("PUSH", cx, cy - r * 0.55);
  text("80", cx - r * 0.55, cy);
  text("MIN", cx + r * 0.55, cy);
  text("ABS", cx, cy + r * 0.55);
 
  fill(175);
  textSize(10);
  text("workout / minutes / add-on", cx, cy + r + 12);
  textAlign(LEFT, TOP);
  textSize(12);
}
 
void drawWeekPanel() {
  float x = uiW() - panelWidth + 10;
  float y = 320;
 
  fill(255);
  textAlign(LEFT, TOP);
  textSize(14);
  text("Week of " + weekLabels[selectedWeek], x, y);
  fill(175);
  textSize(12);
  text(weekCounts[selectedWeek] + " sessions, " + weekTotals[selectedWeek] + " min", x, y + 20);
 
  y += 46;
  if (weekCounts[selectedWeek] == 0) {
    fill(160);
    text("No sessions yet.", x, y);
    text("Add this week's rows to gym.csv", x, y + 16);
    text("and press Run again.", x, y + 32);
  }
  for (Session s : sessions) {
    if (s.week != selectedWeek) continue;
    fill(plateColour(s));
    rect(x, y + 3, 11, 11);
    fill(235);
    String workout = s.type;
    if (s.addon.length() > 0) workout += " + " + s.addon;
    text(dayNames[s.dayIndex] + "   " + workout + "   " + s.minutes + " min", x + 18, y);
    fill(160);
    text(s.time + ", " + s.mood, x + 18, y + 15);
    y += 34;
  }
}
 

// Shapes

 
// A solid cylinder along the Y axis
void drawCylinder(float r, float hgt, int n) {
  drawTube(0, r, hgt, n);
}
 
// A tube along the Y axis: a cylinder with a hole of radius rIn through the middle
// (rIn = 0 makes it solid)
void drawTube(float rIn, float rOut, float hgt, int n) {
  float half = hgt / 2;
 
  // Outside wall
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= n; i++) {
    float a = TWO_PI / n * i;
    normal(cos(a), 0, sin(a));
    vertex(cos(a) * rOut, -half, sin(a) * rOut);
    vertex(cos(a) * rOut,  half, sin(a) * rOut);
  }
  endShape();
 
  // Inside wall (the hole)
  if (rIn > 0) {
    beginShape(QUAD_STRIP);
    for (int i = 0; i <= n; i++) {
      float a = TWO_PI / n * i;
      normal(-cos(a), 0, -sin(a));
      vertex(cos(a) * rIn, -half, sin(a) * rIn);
      vertex(cos(a) * rIn,  half, sin(a) * rIn);
    }
    endShape();
  }
 
  // The two flat faces
  for (int f = -1; f <= 1; f += 2) {
    beginShape(QUAD_STRIP);
    normal(0, f, 0);
    for (int i = 0; i <= n; i++) {
      float a = TWO_PI / n * i;
      vertex(cos(a) * rIn,  f * half, sin(a) * rIn);
      vertex(cos(a) * rOut, f * half, sin(a) * rOut);
    }
    endShape();
  }
}
