float radius = 100;
float height = 250;
int sides = 48;

void setup() {
    size(600, 800, P3D);
    smooth(8);
}

void draw() {
    background(30);
    lights();

    translate(width / 2, height / 2, 0);
    rotateX(map(mouseY, 0, height, -PI, PI));
    rotateY(map(mouseX, 0, width, -PI, PI));

    fill(80, 160, 255);
    stroke(20);
    drawCylinder(radius, height, sides);
}

void drawCylinder(float r, float hgt, int n) {
    float half = hgt / 2;
    
    // Side Hall 
    beginShape(QUAD_STRIP);
    for (int i = 0; i <= n; i++) {
        float angle = TWO_PI / n * i;
        float x = cos(angle) * r;
        float z = sin(angle) * r;
        vertex(x, -half, z);
        vertex(x, half, z);
    }
    endShape();
}
