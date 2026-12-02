/// Which stop a simulated night plays after each game.
enum StopModel {
  /// The old stop (v3): only the last place chooses Build, Save or Roadworks; then everyone builds.
  v3,

  /// The app's stop: every player chooses Build, Save or Roadworks at every stop (stop_controller.dart).
  app,
}
