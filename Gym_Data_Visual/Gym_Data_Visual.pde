import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.Locale;


float barRadius = 5;
float barLength = 440;
float daySpacing = 60;
float weekSpacing = 78;
float plateThickness = 12;
float minPlate = 16;
float maxplate = 34;
int sides = 48;
float rackCentreX = 330;

String[] moods = {"Tired", "Content", "Angry", "Motivated", "Anxious"};
color[] moodCols = {#6E8CB9, #5ABE78, #E14B41, #F0BE3C, #A573D7};
String[] types = {"Push", "Pull", "Legs", "Full Body"};
int[] typesSides = {48, 6, 8, 4};
String[] addons = {"Abs", "Boxing"};
color[] addonCols = {#F0F0F0, #FF8C28};

String[] times = {"Morning", "Midday", "Afternoon", "Evening", "Night", "Late Night"};
float[] timeLight = {1.0, 0.9, 0.8, 0.68, 0.56, 0.45};

String[] dayNames = {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"};


ArrayList<Session> sessions = new ArrayList<Session>();
int numWeeks = 0;
String[] weekLabels;
int[] weekTotals;
int[] weekCounts;
int selectedWeek = 0;
String dateRange = "";






void setup() {
  size(900, 600, P3D);
  surface.setLocation(40, 40);
  textFont(createFont("SansSerif", 16));
  loadData();
  selectedWeek = numWeeks - 1;
}

void draw() {
  background(30);

  //Text labels on the rack
  pushMatrix();
  applyRackTransform();
  drawRackLabels();
  popMatrix();

  //bars and plates
  lights();
  noStroke();
  pushMatrix();
  applyRackTransform();
  for (int w = 0; w < numWeeks; w++) {
    drawBar(w);
  }
  for (Session s : sessions) {
    drawPlate(s);
  }
  popMatrix();



  // Flat 2D panel on top: title, key and week details
  noLights();
  hint(DISABLE_DEPTH_TEST);
  drawTitle();
  drawKey();
  drawWeekPanel();
  hint(ENABLE_DEPTH_TEST);
}
//LOADING THE DATA

class Sessions {
  LocalData date;
  LocalDate monday;
  int week;
  int dayIndex;
  String type, addon, time, mood;
  int minutes;
}

void loadData() {
  Table table = loadTable("gym.csv", "header");
  DateTimeFormatter inFormat = DateTimeFormatter.ofPattern("dd/MM/yy");
  LocalDate firstMonday = null; 
  LocalDate firstDate = null;
  LocalDate lastDate = null; 
  
  for (TableRow row : table.rows()) {
    Session s = new Session();
    s.date = LocalDate.parse(cell(row, "date"), inFormat);
    s.type = cell(row, "type");
    s.addon = cell(row, "addon");
    s.minutes = row.getInt("minutes");
    s.time = cell(row, "time");
    s.mood = cell(row, "mood"); 
  }
  
  s.dayIndex = s.date.getDayOfWeek().getValue() - 1;
  s.monday = s.date.minusDays(s.dayIndex);
  
  if (firstMonday == null || s.monday.isBefore(firstMonday)) firstMonday = s.monday; 
  if (firstDate == null || s.date.isBefore(firstDate)) firstDate = s.date;
  if (lastDate == null || s.date.isAfter(lastDate)) lastDate = s.date;

}
