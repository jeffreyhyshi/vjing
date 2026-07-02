class DvdBox {
  // Image
  PImage image;
  
  // Spring constant, basically
  float k = 0.9;
  
  // Magic number for how fast the DVD rockets out if it hits the corner
  float explode = 2.;
  
  // Ratio of in to out velocity after wall bounce
  float elast = 0.9;
  
  // Initial/default size that the box wants to return to
  PVector defaultBox;
  
  // Position, bounds, velocity, acceleration
  PVector pos;
  PVector box;
  PVector vel;
  PVector accel;
  
  // Variables stored while bouncing off of wall
  CollisionAxis adheredCollision;
  float inVelMag;
  
  // Variable stored while free wobbling
  float freeWobbleVel;
  float freeWobbleAccel;
  
  // Have we exploded or become stuck?
  int stuckExplodedSum = 0;
  int stuckExplodedThreshold = 10;
  
  // Rendering variables
  float alpha = 1.0;
  float scale = 1.0;
  
  // Audio peak accel boost
  float loudBoost = 1.06;
  
  public DvdBox(PImage image, PVector pos, PVector defaultBox, PVector vel) {
    this.image = image;
    this.pos = pos;
    this.defaultBox = defaultBox;
    this.box = defaultBox.copy();
    this.vel = vel;
    this.accel = new PVector(0.0, 0.0);
  }
  
  public void update(float ampVal, PShader shader) {
    // Update velocity and position
    vel.add(accel);
    pos.add(vel);
    
    // Calculate collision and deflection amount based on current position.
    CollisionAxis collision = detectCollision();
    accel = accel(collision);

    if (collision != CollisionAxis.None && collision != CollisionAxis.Multiple) {
      handleWallDeflection(collision);
      freeWobbleVel = 0;
      // First frame of collision
      if (adheredCollision == CollisionAxis.None) {
        adheredCollision = collision;
        inVelMag = vel.mag();
      }
    } else if (collision != CollisionAxis.Multiple) {
      // Check if we are currently stuck to the wall
      if (adheredCollision != null && adheredCollision != CollisionAxis.None) {
        handleWallDeflection(adheredCollision);
        // Check if we have bounced back far enough to un-adhere
        if (vel.mag() >= elast * inVelMag) {
          adheredCollision = CollisionAxis.None;
          inVelMag = 0;
          freeWobbleVel = 0;
        } else {
          accel = accel(adheredCollision);
        }
      } else {
        freeWobbleAccel = k * (defaultBox.x - box.x);
        freeWobbleVel += elast * freeWobbleAccel;
        freeWobbleVel *= 0.9;
        deflectBox(CollisionAxis.None, freeWobbleVel);
      }
    }
    
    float boost = isLoud(ampVal) ? loudBoost : 1.0;
    vel.mult(boost);
    
    if (stuckOrExploded()) {
      fadeOut();
    }
    this.box.x *= scale;
    this.box.y *= scale;
    shader.set("u_dvd_box", box.x, box.y);
    shader.set("u_dvd_pos", pos.x, pos.y);
    this.image.mask(filledIntArray((int) (alpha * 255.0), (int) image.pixels.length));
    image(this.image, this.pos.x, this.pos.y, this.box.x, this.box.y);
  }
  
  // The DVD has been banished
  public boolean faded() {
    return alpha <= 0.0 || scale <= 0.0 || scale > 10.0;
  }
  
  void fadeOut() {
    this.alpha -= 0.005;
    this.scale += 0.0001;
  }
  
  // Has this dvd exploded?
  boolean stuckOrExploded() {
    return stuckExplodedSum > stuckExplodedThreshold;
  }
  
  private PVector accel(CollisionAxis collision) {
    switch(collision) {
      case XLeft:
        return new PVector(k * (defaultBox.x - box.x), 0.0);
      case XRight:
        return new PVector(-k * (defaultBox.x - box.x), 0.0);
      case YTop:
        return new PVector(0.0, k * (defaultBox.y - box.y));
      case YBottom:
        return new PVector(0.0, -k * (defaultBox.y - box.y));
      case Multiple:
        return new PVector(-explode * vel.x, -explode * vel.y);
      default:
        return new PVector(0.0, 0.0);
    }
  }
  
  // Handles deflection as we are stuck to the wall
  private void handleWallDeflection(CollisionAxis collision) {
    if (collision == CollisionAxis.XLeft) {
      deflectBox(collision, -1.0 * pos.x);
    } else if (collision == CollisionAxis.XRight) {
      deflectBox(collision, pos.x + box.x - width);
    } else if (collision == CollisionAxis.YTop) {
      deflectBox(collision, -1.0 * pos.y);
    } else if (collision == CollisionAxis.YBottom) {
      deflectBox(collision, pos.y + box.y - height);
    }
  }
  
  private void deflectBox(CollisionAxis collision, float deflect) {
    if (collision == CollisionAxis.XLeft) {
      deflect = min(box.x - 1, deflect);
      box.set(box.x - deflect, box.y + deflect); 
      pos.set(pos.x + deflect, pos.y - 0.5 * deflect);
    } else if (collision == CollisionAxis.XRight) {
      deflect = min(box.x - 1, deflect);
      box.set(box.x - deflect, box.y + deflect);
      pos.set(pos.x, pos.y - 0.5 * deflect);
    } else if (collision == CollisionAxis.YTop) {
      deflect = min(box.y - 1, deflect);
      box.set(box.x + deflect, box.y - deflect);
      pos.set(pos.x - 0.5 * deflect, pos.y + deflect);
    } else if (collision == CollisionAxis.YBottom) {
      deflect = min(box.y - 1, deflect);
      box.set(box.x + deflect, box.y - deflect);
      pos.set(pos.x - 0.5 * deflect, pos.y);
    } else if (collision == CollisionAxis.None) {
      deflect = min(box.x - 1, deflect);
      box.set(box.x + deflect, box.y - deflect);
      pos.set(pos.x - 0.5 * deflect, pos.y + 0.5 * deflect);
    }
  }
  
  private CollisionAxis detectCollision() {
    CollisionAxis result = CollisionAxis.None;
    int multiple = 0;
    if (pos.x < 0) {
      result = CollisionAxis.XLeft;
      multiple += 1;
    }
    if (pos.x + box.x > width) {
      result = CollisionAxis.XRight;
      multiple += 1;
    }
    if (pos.y < 0) {
      result = CollisionAxis.YTop;
      multiple += 1;
    }
    if (pos.y + box.y > height) {
      result = CollisionAxis.YBottom;
      multiple += 1;
    }
    if (multiple > 1) {
      stuckExplodedSum += multiple;
      return CollisionAxis.Multiple;
    }
    return result;
  }
}
