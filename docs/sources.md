# Источники и границы применения

В [каталогах](../app/assets/knowledge/) правило ссылается на факты через поле `facts`. Для каждого факта указаны раздел публикации и краткое содержание. Ниже приведены 12 источников и 26 идентификаторов фактов без префикса вида. Дата обращения указана в поле `accessed`.

## Собака

| Материал | Что удалось проверить |
|---|---|
| [Byosiere, Espinosa и Smuts, 2016](https://doi.org/10.1016/j.beproc.2016.02.007) · [Полный текст, PDF](https://bpb-us-w2.wpmucdn.com/about.illinoisstate.edu/dist/6/45/files/2019/10/byosiere-epinosa-smuts-2016-invest-funct-of-play-bows-in-adult-pet-dogs.pdf) | `play_sequence`, `play_visibility`. Аннотация и § 3.1.1 описывают паузу и возобновление парной игры. В § 3.1.5 собаки видели друг друга в 409 из 414 случаев. На четыре пары пришлось 316 поклонов. Эти данные относятся к игравшим друг с другом взрослым собакам. |
| [Dogs Trust](https://www.dogstrust.org.uk/dog-advice/understanding-your-dog/body-language) | `play_cues`, `calm_cues`, `retreat_cues`, `distance_cues`. Описаны поклон, прыжки, мягкий взгляд, поза в покое, перенос веса назад и сочетание напряжения, пристального взгляда и обнажённых зубов. В последнем случае рекомендовано увеличить дистанцию. |
| [PDSA](https://www.pdsa.org.uk/pet-help-and-advice/looking-after-your-pet/puppies-dogs/canine-body-language) | `relaxed_cues`, `worry_cues`, `warning_cues`. Сверены признаки расслабления и беспокойства, а также предупреждающие сочетания позы, ушей и взгляда. |

В `dog.context` участник игры меняется. Более общая трактовка опирается на Dogs Trust, а результат исследования пар собак на игру с человеком не переносится.

## Кошка

| Материал | Что удалось проверить |
|---|---|
| [Deputte и соавторы, 2021](https://www.mdpi.com/2076-2615/11/9/2752) | `human_approaches`. При подходе к людям кошки часто поднимали хвост и затем тёрлись о человека. В аннотации указано 10 взаимодействий с людьми, в § 3.3 и на рисунке 7 их 104. Каталог использует качественный вывод. |
| [Cats Protection о хвосте](https://www.cats.org.uk/cats-blog/why-do-cats-have-tails) | `tail_signs`, `tail_alarm`. Различаются вертикальный хвост, изгиб кончика при приветствии и распушение по всей длине. |
| [Cats Protection о трении](https://www.cats.org.uk/cats-blog/why-does-my-cat-rub-against-me) | `rub_motives`. Пункты 1 и 3 допускают и приветствие после разлуки, и привлечение внимания. |
| [Cats Protection о следовании за человеком](https://www.cats.org.uk/cats-blog/why-does-my-cat-follow-me-around) | `follow_motives`. В пунктах 1–3 рассмотрены внимание, ожидание еды и стремление быть рядом. |
| [Cats Protection о позе и звуках](https://www.cats.org.uk/help-and-advice/cat-behaviour/cat-body-language) | `purr_ambiguity`, `relaxed_face`, `warning_signs`. Сверены положение глаз, ушей и усов в покое, попытка спрятаться, шипение и неоднозначность мурлыканья. |
| [Blue Cross](https://www.bluecross.org.uk/advice/cat/behaviour-and-training/what-is-your-cats-tail-telling-you) | `pet_warning`. В разделе «Tail twitching» подёргивание хвоста при поглаживании названо возможным признаком дискомфорта. Сайт может запросить проверку браузера. |

В `cat.close` возможны обе версии. Выбор обстановки, равенство баллов и поправка от отзыва задаются приложением. Четыре страницы Cats Protection принадлежат одной организации.

## Кролик

| Материал | Что удалось проверить |
|---|---|
| [RSPCA](https://www.rspca.org.uk/en/adviceandwelfare/pets/rabbits/behaviour) | `attention`, `low_posture`, `rest_posture`, `boxing`. Взгляд в одну точку и уши вперёд описаны вместе. Есть оговорка для вислоухих кроликов. Сверены вытянутая поза в покое, напряжение у пола, топот, удары передними лапами и рычание. |
| [PDSA](https://www.pdsa.org.uk/pet-help-and-advice/looking-after-your-pet/rabbits/rabbit-body-language) | `at_ease`, `noise_response`, `batting_response`. Сверены движения носа при отдыхе, короткое замирание от шума и признаки дискомфорта при приближении человека. |
| [Rabbit Welfare Association & Fund](https://rabbitwelfare.co.uk/welfare-need/rearing-up/) | `vantage`. Кролик может встать на задние лапы после незнакомого звука. Различаются опора на всю стопу при осмотре и подъём на пальцы при попытке дотянуться. |

В `rabbit.result` трактовки совместимы. Настороженность опирается на описание RSPCA, осмотр после звука — на RWAF.

Источники описывают наблюдаемое поведение. Условия допуска, точные сочетания признаков, их веса и пороги выбраны в проекте. Сверка публикаций не измеряет точность приложения на животных и не заменяет экспертную проверку.
