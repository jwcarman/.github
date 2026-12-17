/*
 * Copyright © 2026 James Carman
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
package org.jwcarman.fixture.beta;

/** A fixture class for the shared workflows' self-test. */
public final class Beta {

  private Beta() {}

  /** Returns the larger of two numbers. */
  public static int max(int a, int b) {
    return a >= b ? a : b;
  }

  /** Clamps a number to zero or more. */
  public static int nonNegative(int a) {
    return a < 0 ? 0 : a;
  }
}
