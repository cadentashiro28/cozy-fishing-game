# Decisions made and why

Newest last. All from the first brainstorm, December 2026.

| Decision | Why |
|---|---|
| 3D and controller-first | Less animation, and it suits physical stick mechanics |
| Skillful mechanics in a chill game | The contrast is the fun |
| Cozy, no danger, no spook | Desired mood |
| One tabby cat, no other companions | More intimate than a group of animals |
| Beach awakening | Introduces every core activity naturally |
| No ending | Open-ended, like *Call of the Wild* |
| Feed, mount, or release | Makes every good catch a meaningful choice |
| Restoring water and island | Strengthens the endless game |
| LB/RB turn the head while paddling | Both sticks stay on the paddle, so you can look around without stopping |
| First person | Far less to model and animate, and bumper head turns feel natural |
| Triggers are an optional boost | Low stakes: sticks alone move the boat at default speed |
| Godot, PC first | Free, light enough for the test laptop, and its files are editable text. Console support would need outside help |
| Git for version control | Safe to experiment, and history survives between sessions |
| Placeholder art first | Prove the game is fun before spending effort on art |
| Keyboard paddling needs an A + D rhythm, with no W | Holding W was too consistent and straight compared with rolling the sticks |
| A and D swing the paddles forward, and letting go pulls | When holding pulled, A + D + Space could all be pressed at once, so the boost took no timing |
| Boosts stop getting stronger above 0.9 stick turns per second | Fast spinning let the controller beat the keyboard's top speed |
| Rushing the stick's return weakens the next stroke | Pulling normally and flicking the return passed 7 m/s |
| Keyboard blades hurry to catch up with a slightly early key | A small tempo error cost far more on keyboard than on controller |
| A second paddle style, the alternating sweep paddle | A different rhythm from the same motions, at a similar top speed |
| Optional two-player split screen on the lake and in the race | Lets a second person join on another controller or the keyboard |
| Tighter boost timing, strictest on keyboard | Raises the skill ceiling. The controller also takes stick control, so keys need harder timing to match |
| Foam sprays from the bow after a perfect boost | Shows a perfect hit in the world instead of on a meter |
| Friends race online on desktop, with releases on GitHub | Simple to update, and desktop games can use UDP, which keeps the delay low |
| Each game moves its own boat, and the server shares positions | Paddling never waits for the network |
| The GitHub repository is public | Friends can download releases without an account |
| Fishing and racing get different looks | Fishing sells atmosphere. Racing sells control, course, and speed, so scenery must not compete with the rocks |
| Fishing aims at an average or low-to-mid gaming PC, racing at any computer | Atmosphere needs a stronger computer. A race needs everyone's friends to be able to join |
| Both stay in one project for now | They share the boat, paddling, water, and lake, so each fix is made once |
| Tutorial tracks teach one idea each, and race tracks combine them | New players learn step by step, while race tracks stay worth replaying |
