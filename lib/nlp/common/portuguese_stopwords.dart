/// Frequent Portuguese words that carry little meaning on their own.
/// Used to ignore noise when scoring sentences with TF-IDF.
final Set<String> portugueseStopwords =
    '''
  a à ao aos apenas após aquela aquele aqui as às até cada com como contra da
  das de dela dele deles demais depois desde dessa desse desta deste do dos
  durante e é ela elas ele eles em entre era essa essas esse esses esta está
  estão estas este estes eu foi foram há isso isto já la lhe lo mais mas me
  mesmo meu minha muito na nas nem no nos nós num numa o os ou para pela pelas
  pelo pelos por qual quando que quem se sem ser seu seus sua suas são só
  também tem têm ter teve tinha um uma umas uns vez vezes sobre sendo seja onde
  nesta neste nessa nesse assim ainda bem ano anos dia dias mês meses conforme
  segundo através forma
'''
        .trim()
        .split(RegExp(r'\s+'))
        .toSet();
