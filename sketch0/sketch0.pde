import processing.sound.*;

float ampMax = 0.0;
PShader shader;
PImage soup;
AudioIn in;
Amplitude amp;
BeatDetector beat;
int resetAmpMaxSeconds = 2;

String[] imageNames = new String[] {"soup.jpg", "soup2.jpg", "soup4.jpeg", "soup5.png"};
ArrayList<DvdBox> dvds;
PVector dvdPos;
PVector dvdVel;
PVector origDvdBox = new PVector(300, 300);
PVector dvdBox;
float jelloDisplacement;

ArrayList<Float> audioAmpWindow;
FloatList dvdJelloFrames = new FloatList(1.0, 0.9, 0.7, 0.4, 0.1);
int jelloCycles = 5;
// Tracks how many frames deep we are in the jello animation
// Total frames: jelloCycles * 4 * dvdJelloFrames.size()
int totalJelloFrames = jelloCycles * 4 * dvdJelloFrames.size();
int curJelloFrame;

float collisionDecay = .95;
float friction = .01;

void setup() {
  fullScreen(P2D, 2);
  // Shaders files must be in the "data" folder to load correctly
  shader = loadShader("soup.glsl"); 
  stroke(0, 102, 153);
  
  soup = loadImage("soup.jpg");
  dvdVel = new PVector(0.25, 0.25);
  dvdPos = new PVector(0, 0);
  audioAmpWindow = new ArrayList<Float>();
  curJelloFrame = 0;
  dvdBox = origDvdBox.copy();
  
  dvds = new ArrayList();
  dvds.add(randomizedDvdBox());
  
  in = new AudioIn(this, 0);
  amp = new Amplitude(this);
  beat = new BeatDetector(this);
  in.start();
  amp.input(in);
  beat.input(in);
  beat.sensitivity(100);
}

enum Axis {
  X, Y, None
}

enum CollisionAxis {
  XLeft, YTop, XRight, YBottom, Multiple, None
}

boolean isLoud(float amp) {
  return ampMax < amp;
}

DvdBox randomizedDvdBox() {
  DvdBox result = new DvdBox(
    loadImage(imageNames[(int) random(imageNames.length)]),
    new PVector(random(10, 300), random(10, 200)),
    new PVector(random(200, 300), random(200, 300)),
    new PVector(-5, 5)
  );
  result.k = random(0.1, 0.6);
  return result;
}

// Rolling average of n last audio analyzes
float audioAmpRollingUpdate(float ampVal, int n) {
  if (audioAmpWindow.size() >= n) {
    audioAmpWindow.remove(0);
  }
  audioAmpWindow.add(ampVal);
  return (float) audioAmpWindow.stream().mapToDouble(val -> val).sum() / audioAmpWindow.size();
}

CollisionAxis collidedWithEdge(PVector pos, PVector box) {
  if (pos.x < 0) {
    return CollisionAxis.XLeft;
  } else if (pos.x + box.x > width) {
    return CollisionAxis.XRight;
  } else if (pos.y < 0) {
    return CollisionAxis.YTop;
  } else if (pos.y + box.y > height) {
    return CollisionAxis.YBottom;
  }
  return CollisionAxis.None;
}

Axis didCollideWithEdge(PVector pos, PVector box) {
  if (pos.x < 0 || pos.x + box.x > width) {
    return Axis.X;
  } else if (pos.y < 0 || pos.y + box.y > height) {
    return Axis.Y;
  }
  return Axis.None;
}

void updateAmpMax(float ampVal) {
  ampMax = ampMax < ampVal ? ampVal : ampMax;
  // Reset ampMax every once in a while.
  if (millis() % (1000 * resetAmpMaxSeconds) < 50) {
    ampMax = 0.0;
  }
  
  // DEBUG
  if (ampMax == ampVal) println(ampMax);
}

int[] filledIntArray(int val, int length) {
  int[] result = new int[length];
  for (int i = 0; i < length; i++) {
   result[i] = val; 
  }
  return result;
}

void updateAndDrawDvd(DvdBox dvd, float ampVal) {
  dvd.update(ampVal, shader);
}

void draw() {
  background(0);
  float ampVal = amp.analyze();
  
  for (DvdBox dvd : dvds) {
      updateAndDrawDvd(dvd, ampVal);
  }
  if (dvds.removeIf(dvd -> dvd.faded())) {
    dvds.add(randomizedDvdBox());
  }
  
  shader.set("u_resolution", float(width), float(height));
  shader.set("u_time", millis()/1000.0);
  shader.set("u_mouse", float(mouseX), float(mouseY));
  shader.set("u_audio", audioAmpRollingUpdate(ampVal, 5));
  shader.set("u_audio_raw", ampVal);
  filter(shader);
  
  updateAmpMax(ampVal);
}
