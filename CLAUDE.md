# CLAUDE.md

## Comentários no código

- Não adicione comentários (`//` ou `///`) em código novo ou alterado.
- O código deve se explicar por nomes claros de classes, funções e variáveis.
- Comente apenas trechos de alta complexidade de leitura/entendimento, por exemplo:
  - expressões regulares (mostre um exemplo do que casa);
  - algoritmos não triviais (TF-IDF, regras de NER, escopo de negação);
  - contornos de limitações de plataforma/biblioteca e decisões não óbvias
    (o "porquê", nunca o "o quê").
- Não escreva comentários que repetem o que o código já diz, nem doc comments
  em classes, campos, getters ou widgets simples.
- Não remova os comentários `//` vazios no fim de linhas: eles impedem o
  `dart format` de reagrupar listas.
