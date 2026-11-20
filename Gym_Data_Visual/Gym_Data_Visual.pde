float radius = 12;
float height = 400;
int sides = 48;
float plateRadius = 90;
float plateThickness = 20;
float plateOffset = 140;

void setup() {
    size(600, 450, P3D);
    surface.setLocation(100, 100);
}

void draw() {
    background(30);
    lights();
    
    translate(width / 2, height / 2, 0);
    
    // Mouse left = anti-clockwise, mouse right = clockwise
    float angle = map(mouseX, 0, width, -PI, PI);
    rotateZ(angle);
    
    rotateZ(HALF_PI);
    
    fill(147, 145, 145);
    noStroke();
    drawCylinder(radius, height, sides);
    
    fill(60);
    
    pushMatrix();
    translate(0, -plateOffset, 0); // Left plate 
    drawCylinder(plateRadius, plateThickness, sides);
    popMatrix();
    
    pushMatrix();
    translate(0, plateOffset, 0);
    drawCylinder(plateRadius, plateThickness, sides);
    popMatrix();
    
    

    
}

void drawCylinder(float r, float hgt, int n) {
    float half = hgt / 2;
    
    // Side Hall 
    beginShape(QUAD_STRIP);
    for (int i = 0; i <=n; i++) {
      float angle = TWO_PI / n * i;
      float x = cos(angle) * r;
      float z = sin(angle) * r;
      vertex(x, -half, z);
      vertex(x, half, z);
    }
    endShape();
    
    beginShape(TRIANGLE_FAN);
    vertex(0, -half, 0);
    for (int i = 0; i <= n; i++) {
      float angle = TWO_PI / n * i;
      vertex(cos(angle) * r, -half, sin(angle) * r);
    } 
    endShape(); 
    
    beginShape(TRIANGLE_FAN);
    vertex(0, half, 0);
    for (int i=0; i <= n; i++) {
      float angle = TWO_PI / n * i;
      vertex(cos(angle) * r, half, sin(angle) * r);
    }
    endShape();
    
      
}
