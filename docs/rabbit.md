# Как трактуются сигналы кролика

В [каталоге кролика](../app/assets/knowledge/rabbit.json) у каждого факта есть поле `section` с названием раздела публикации. В таблице идентификаторы приведены без префикса `rabbit.`.

| Источник | Факты | На чём основаны правила |
|---|---|---|
| [RSPCA](https://www.rspca.org.uk/en/adviceandwelfare/pets/rabbits/behaviour#:~:text=Signs%20of%20a%20happy%20rabbit) | `attention`, `low_posture`, `rest_posture`, `boxing`, `relaxed_ears`, `companions` | Поза и положение ушей при отдыхе и настороженности, защитные удары лапами, контакт с сородичем. У вислоухих кроликов особенно важны остальные признаки. |
| [PDSA](https://www.pdsa.org.uk/pet-help-and-advice/looking-after-your-pet/rabbits/rabbit-body-language#:~:text=Stress%20in%20rabbits) | `at_ease`, `noise_response`, `batting_response`, `hop`, `ease_and_curiosity`, `withdrawal`, `alarm` | Прыжки с поворотом, отдых, замирание, уход, топот и удары лапами. Замирание после шума оценивается отдельно от длительной неподвижности. |
| [RWAF · Стойка](https://rabbitwelfare.co.uk/welfare-need/rearing-up/#:~:text=What%20is%20the%20behaviour) | `vantage` | Опора на всю стопу при осмотре и подъём на пальцы, когда кролик тянется вверх. Важны положение лап и доступность корма. |
| [RWAF · Укрытие](https://rabbitwelfare.co.uk/welfare-need/hiding/#:~:text=What%20is%20this%20behaviour) | `shelter` | Уход в укрытие после шума или приближения человека. Без такого события кролик мог просто уйти отдыхать. |
| [RWAF · Копание](https://rabbitwelfare.co.uk/welfare-need/digging/#:~:text=What%20is%20the%20behaviour) | `burrow`, `hidden_food` | Копание передними лапами может быть связано с устройством норы, поиском еды или прохладного места. |
| [RWAF · Поиск корма](https://rabbitwelfare.co.uk/welfare-need/foraging/#:~:text=How%20can%20we%20enable%20rabbits%20to%20show%20this%20behaviour) | `hay_search` | Перебирание сена в поисках отдельных стеблей или гранул. Копание и поиск еды могут происходить одновременно. |
| [Best Friends Animal Society](https://bestfriends.org/pet-care-resources/pet-rabbit-body-language-and-bunny-behavior#:~:text=Soft%20or%20loud%20teeth%20grinding%20noise) | `side_rest`, `teeth`, `object_play`, `scent`, `circling` | Отдых на боку, звуки зубами, игра, пахучие метки и круги у ног. Для версии о приятном контакте важны тихий звук и расслабленная поза. |
| [Marinell Harriman · Rabbit.org](https://rabbit.org/behavior/rabbitspeake/#:~:text=Basic%20Vocabulary) | `nose_contact`, `soft_calls`, `vocal_warning` | Наблюдения за касаниями носом, гудением и рычанием. Тихое гудение встречается и в ожидании еды, и при ухаживании. |
| [Cottontails · Why does my rabbit…?](https://bunny.org.uk/why-does-my-rabbit/#:~:text=Run%20around%20my%20feet) | `circling_food` | Круги у ног могут сопровождать ожидание еды, просьбу о ласке или ухаживание. Правило `expect_food` требует тихого гудения и ситуации кормления. |
| [Hoffman и соавт., 2010](https://pubmed.ncbi.nlm.nih.gov/19857527/) · [Страница издателя](https://www.sciencedirect.com/science/article/pii/S0166432809006299#:~:text=Abstract) | `new_object` | В эксперименте с самцами изучали, как свойства новых предметов влияли на частоту меток подбородком. Правило не определяет по метке характер животного. |

В правиле `reach` подъём на пальцы и стойка на задних лапах учитываются вместе с ситуацией кормления. Направленный взгляд встречается и при осмотре обстановки, поэтому с пятой редакции каталога он не увеличивает оценку этой версии. В разборе по-прежнему видно, был ли взгляд отмечен.

Уверенность показывает совпадение наблюдений с правилом. Веса заданы в каталоге. В источниках нет измеренных вероятностей для этих сочетаний признаков.
