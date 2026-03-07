import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class Home extends StatelessWidget {
  Home({super.key});

  final Uri polytechnicienProgramURL = Uri.parse(
      "https://programmes.polytechnique.edu/en/ingenieur-polytechnicien-program/ingenieur-polytechnicien-program");
  final Uri resumeURI = Uri.parse("https://ilabiad.github.io/resume.pdf");
  final Uri mvaURI = Uri.parse("https://www.master-mva.com/");
  final Uri oTeytaudURL =
      Uri.parse("https://scholar.google.com/citations?user=xsCcLZ8AAAAJ&hl=en");
  final Uri jKempeURL = Uri.parse("https://cims.nyu.edu/~kempe/");
  final Uri mKowalskiURL =
      Uri.parse("https://hebergement.universite-paris-saclay.fr/mkowalski/");
  final Uri mSchoenauerURL = Uri.parse("https://www.lri.fr/~marc/");

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 15.0),
            child: Text(
              "About Me",
              style: Theme.of(context)
                  .textTheme
                  .headlineLarge
                  ?.copyWith(color: Colors.black),
            ),
          ),
          const SizedBox(
            height: 20,
          ),
          RichText(
            text: TextSpan(
                style: Theme.of(context).textTheme.bodyMedium,
                children: [
                  const TextSpan(
                      text: "I am currently a PhD student at FAIR Paris "
                          "(Fundamental AI Research lab at Meta) and Université Paris-Saclay, "
                          "advised by "),
                  TextSpan(
                      text: "Julia Kempe",
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(decoration: TextDecoration.underline),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () => _launchUrl(jKempeURL)),
                  const TextSpan(text: ", "),
                  TextSpan(
                      text: "Matthieu Kowalski",
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(decoration: TextDecoration.underline),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () => _launchUrl(mKowalskiURL)),
                  const TextSpan(text: " and "),
                  TextSpan(
                      text: "Marc Schoenauer",
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(decoration: TextDecoration.underline),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () => _launchUrl(mSchoenauerURL)),
                  const TextSpan(text: ", and previously by "),
                  TextSpan(
                      text: "Olivier Teytaud",
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(decoration: TextDecoration.underline),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () => _launchUrl(oTeytaudURL)),
                  const TextSpan(text: "."),
                ]),
          ),
          RichText(
              text: TextSpan(
                  style: Theme.of(context).textTheme.bodyMedium,
                  children: [
                const TextSpan(text: "I obtained my engineering degree from "),
                TextSpan(
                    text: "Ecole Polytechnique",
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(decoration: TextDecoration.underline),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => _launchUrl(polytechnicienProgramURL)),
                const TextSpan(
                    text: " where I majored in applied mathematics."),
              ])),
          RichText(
              text: TextSpan(
                  style: Theme.of(context).textTheme.bodyMedium,
                  children: [
                const TextSpan(
                    text:
                        "I also hold a Master's degree from École Normale Supérieure Paris-Saclay"
                        " where I studied "),
                TextSpan(
                  text: "Mathematics for vision and learning (MVA)",
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(decoration: TextDecoration.underline),
                  recognizer: TapGestureRecognizer()
                    ..onTap = () => _launchUrl(mvaURI),
                ),
                const TextSpan(text: ".\n")
              ])),
          RichText(
              text: TextSpan(
                  style: Theme.of(context).textTheme.bodyMedium,
                  children: [
                const TextSpan(
                    text:
                        "You can find more about my academic background below, "
                        "or take a look at my "),
                TextSpan(
                    text: "CV",
                    style: const TextStyle(
                      decoration: TextDecoration.underline,
                    ),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => _launchUrl(resumeURI)),
                const TextSpan(text: " for more details :)")
              ])),
          const SizedBox(
            height: 200,
          ),
          Text(
            "A short Curriculum vitae",
            style: Theme.of(context)
                .textTheme
                .headlineLarge
                ?.copyWith(color: Colors.black),
          ),
          const SizedBox(
            height: 30,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        "Education",
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(color: Colors.black),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                          "2025 - Present: PhD student at FAIR, Université Paris-Saclay"),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                          "2023 - 2024: ENS Paris-Saclay, Master M2 Mathematics, Vision, Learning (MVA)"),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                          "2020 - 2024: Ecole Polytechnique, Engineering degree (specialization in Applied Mathematics)"),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        "Internships",
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(color: Colors.black),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text("2024: Research intern at Meta FAIR"),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child:
                          Text("2023: Research intern at INRIA (MAGNET team)"),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text("2022: Research intern at ReciTAL"),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 100,
          )
        ],
      ),
    );
  }

  Future<void> _launchUrl(Uri url) async {
    if (!await launchUrl(url)) {
      throw Exception('Could not launch $url');
    }
  }
}
