extends RefCounted

const STORIES := {
 "Mara": [
  "6 月 17 日，我和姐姐坐在柠檬咖啡馆的六号桌。第二天，我坐车去了马赛。\n\n她总问我什么时候回来。我还没有答案。可那一天，我一直记得。\n\n我自己一动笔，就忍不住解释。能不能用这些纸，替我留下那一天？",
  "On June 17 my sister and I sat at table six in the Lemon Café. The next morning I took the train to Marseille.\n\nShe keeps asking when I’ll be back. I don't know yet. I do remember that day.\n\nWhenever I write, I end up explaining myself. Could you use these scraps to tell her what I remember?"
 ],
 "Theo": [
  "以前尼科总说，我写的歌只敢在房间里唱。那次我们吵得很难看。\n\n上周，我真的在唱片店唱了《夏日杂音》。他没有来。\n\n我想让他知道，又不想郑重其事地写一封道歉信。你们贴出来的信，或许刚好。",
  "Nico used to say I'd only ever sing my songs in my room. We had a pretty ugly fight about it.\n\nLast week I sang Summer Static at the record shop. He wasn't there.\n\nI want him to know. A formal apology wouldn't sound like me. Could you put a letter together?"
 ],
 "June": [
  "十五岁时，贝尔老师在我的课本旁边写：别因为房间太小，就让自己也变得渺小。\n\n我把那一页留到了现在。想谢谢她，却总写得像一次很郑重的告别。\n\n其实我还想约她喝茶。帮我拼一封轻一点的信，好吗？",
  "When I was fifteen, Ms. Bell wrote in my margin: Don’t make yourself smaller just because the room is.\n\nI've kept that page. Whenever I try to thank her, it comes out sounding like goodbye.\n\nI'd still like to take her out for tea. Could you help me say it?"
 ]
}
const REPLIES := {
	"Mara": "She wrote back. She didn’t ask when I’d come home. She said they changed the lamp at table six. She cut this word out for me.",
	"Theo": "Nico came in and bought a record. He didn’t bring up the fight. He just asked if I’d be singing next week.",
	"June": "Ms. Bell kept my essay too, tucked inside a book with a missing cover. We’re having tea on Thursday."
}
const BOUNDARIES := {
	"Mara": ["我还没定回去的日子。", "I still haven't set a date to go back."],
	"Theo": ["我不想把它写成一封道歉信。", "I don't want to make it a formal apology."],
	"June": ["我还会去看她。别写成告别。", "I'll see her again. Please don't make it a goodbye."]
}
const MISSING := {
	"Mara": ["六号桌那一天，她看得出来吗？", "Will she recognize that day at table six?"],
	"Theo": ["想让尼科知道，我真的上台唱过了。", "I'd like Nico to know I really did sing on stage."],
	"June": ["我想谢谢她留在书页边上的那句话。", "I'd like to thank her for the words she left in the margin."]
}
const SEA := [
 {
  "letter_id": "offline_solmere_01",
  "fictional": true,
  "fragment_list": [
   {
    "word": "I KEEP",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "LEAVING",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "before",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "ANYTHING",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   },
   {
    "word": "CAN BECOME",
    "position": [
     18,
     192
    ],
    "rotation": -1,
    "style": 1
   },
   {
    "word": "HOME",
    "position": [
     128,
     240
    ],
    "rotation": -2,
    "style": 3
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ],
   [
    18,
    192
   ],
   [
    128,
    240
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2,
   -1,
   1
  ],
  "paper_type": "cotton",
  "stamp": "Lemon",
  "shareable_fragments": [
   "LEAVING",
   "ANYTHING",
   "HOME"
  ]
 },
 {
  "letter_id": "offline_solmere_02",
  "fictional": true,
  "fragment_list": [
   {
    "word": "TODAY",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "I LEFT",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "A LIGHT",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "ON",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   },
   {
    "word": "FOR MYSELF",
    "position": [
     18,
     192
    ],
    "rotation": -1,
    "style": 1
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ],
   [
    18,
    192
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2,
   -1
  ],
  "paper_type": "cotton",
  "stamp": "Lighthouse",
  "shareable_fragments": [
   "LIGHT",
   "TODAY",
   "MYSELF"
  ]
 },
 {
  "letter_id": "offline_solmere_03",
  "fictional": true,
  "fragment_list": [
   {
    "word": "THE LAST",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "FERRY",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "WAITED",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "ONE MORE",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   },
   {
    "word": "MINUTE",
    "position": [
     18,
     192
    ],
    "rotation": -1,
    "style": 1
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ],
   [
    18,
    192
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2,
   -1
  ],
  "paper_type": "cotton",
  "stamp": "Train",
  "shareable_fragments": [
   "WAITED",
   "FERRY",
   "MINUTE"
  ]
 },
 {
  "letter_id": "offline_solmere_04",
  "fictional": true,
  "fragment_list": [
   {
    "word": "I AM",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "LEARNING",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "TO SAY",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "NO",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   },
   {
    "word": "SOFTLY",
    "position": [
     18,
     192
    ],
    "rotation": -1,
    "style": 1
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ],
   [
    18,
    192
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2,
   -1
  ],
  "paper_type": "cotton",
  "stamp": "Lemon",
  "shareable_fragments": [
   "LEARNING",
   "NO",
   "SOFTLY"
  ]
 },
 {
  "letter_id": "offline_solmere_05",
  "fictional": true,
  "fragment_list": [
   {
    "word": "SOME DAYS",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "THE SEA",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "IS ENOUGH",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ]
  ],
  "rotations": [
   -2,
   1,
   0
  ],
  "paper_type": "cotton",
  "stamp": "Lighthouse",
  "shareable_fragments": [
   "SEA",
   "ENOUGH",
   "DAYS"
  ]
 },
 {
  "letter_id": "offline_solmere_06",
  "fictional": true,
  "fragment_list": [
   {
    "word": "DAD KEPT",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "MY DRAWING",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "IN HIS",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "WORK COAT",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2
  ],
  "paper_type": "cotton",
  "stamp": "Train",
  "shareable_fragments": [
   "DRAWING",
   "KEPT",
   "COAT"
  ]
 },
 {
  "letter_id": "offline_solmere_07",
  "fictional": true,
  "fragment_list": [
   {
    "word": "I MISS",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "THE PERSON",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "I WAS",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "BEFORE",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   },
   {
    "word": "I KNEW",
    "position": [
     18,
     192
    ],
    "rotation": -1,
    "style": 1
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ],
   [
    18,
    192
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2,
   -1
  ],
  "paper_type": "cotton",
  "stamp": "Lemon",
  "shareable_fragments": [
   "MISS",
   "BEFORE",
   "KNEW"
  ]
 },
 {
  "letter_id": "offline_solmere_08",
  "fictional": true,
  "fragment_list": [
   {
    "word": "AT SIX",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "THE BAKERY",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "KNOWS",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "MY NAME",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2
  ],
  "paper_type": "cotton",
  "stamp": "Lighthouse",
  "shareable_fragments": [
   "SIX",
   "NAME",
   "KNOWS"
  ]
 },
 {
  "letter_id": "offline_solmere_09",
  "fictional": true,
  "fragment_list": [
   {
    "word": "MY OLD",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "RADIO",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "STILL",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "FINDS",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   },
   {
    "word": "A SONG",
    "position": [
     18,
     192
    ],
    "rotation": -1,
    "style": 1
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ],
   [
    18,
    192
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2,
   -1
  ],
  "paper_type": "cotton",
  "stamp": "Train",
  "shareable_fragments": [
   "RADIO",
   "SONG",
   "STILL"
  ]
 },
 {
  "letter_id": "offline_solmere_10",
  "fictional": true,
  "fragment_list": [
   {
    "word": "WE SAT",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "WITHOUT",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "FIXING",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "ANYTHING",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2
  ],
  "paper_type": "cotton",
  "stamp": "Lemon",
  "shareable_fragments": [
   "SAT",
   "WITHOUT",
   "ANYTHING"
  ]
 },
 {
  "letter_id": "offline_solmere_11",
  "fictional": true,
  "fragment_list": [
   {
    "word": "THE GARDEN",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "TOOK",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "ITS TIME",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "SO CAN",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   },
   {
    "word": "I",
    "position": [
     18,
     192
    ],
    "rotation": -1,
    "style": 1
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ],
   [
    18,
    192
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2,
   -1
  ],
  "paper_type": "cotton",
  "stamp": "Lighthouse",
  "shareable_fragments": [
   "GARDEN",
   "TIME",
   "I"
  ]
 },
 {
  "letter_id": "offline_solmere_12",
  "fictional": true,
  "fragment_list": [
   {
    "word": "I SAVED",
    "position": [
     18,
     0
    ],
    "rotation": -2,
    "style": 1
   },
   {
    "word": "A SEAT",
    "position": [
     128,
     48
    ],
    "rotation": 1,
    "style": 3
   },
   {
    "word": "FOR",
    "position": [
     18,
     96
    ],
    "rotation": 0,
    "style": 2
   },
   {
    "word": "TOMORROW",
    "position": [
     128,
     144
    ],
    "rotation": 2,
    "style": 4
   }
  ],
  "positions": [
   [
    18,
    0
   ],
   [
    128,
    48
   ],
   [
    18,
    96
   ],
   [
    128,
    144
   ]
  ],
  "rotations": [
   -2,
   1,
   0,
   2
  ],
  "paper_type": "cotton",
  "stamp": "Train",
  "shareable_fragments": [
   "SEAT",
   "SAVED",
   "TOMORROW"
  ]
 }
]
