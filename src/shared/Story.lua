-- Abyss Surge :: Narrativa (Aetheron). Diálogos según rango del jugador.

local Story = {}

Story.Intro = {
	{ Speaker = "Vex", Text = "...Despertaste. Hace mil años el Abismo partió Aetheron en pedazos." },
	{ Speaker = "Vex", Text = "No recordás tu nombre. Pero sentís el llamado, ¿verdad?" },
	{ Speaker = "Lyra", Text = "¡Ey! ¿Estás bien? La aldea fue atacada y te encontré entre los escombros." },
	{ Speaker = "Lyra", Text = "Ese brillo en tus manos... eres un Cazador Despierto. Elegí tu camino." },
}

-- Diálogos de Lyra (mentora) por índice de rango
Story.Lyra = {
	[1] = { "Soy Lyra, cazadora retirada de rango C.", "La Grieta de los Goblins está al norte. Empezá por ahí: 3 pisos y un jefe.", "Usá Q, E, R y F para tus poderes. Shift para esquivar los golpes del jefe." },
	[2] = { "¡Rango D! Ya no sos un novato.", "Conocí a otro cazador como vos... se llama Kael. Tené cuidado con él.", "El Bosque Marchito te espera. Los lobos atacan en manada." },
	[3] = { "Rango C. Igual que yo en mis mejores días.", "Cazadores están desapareciendo cerca de la Cripta Hueca.", "Evolucioná tus poderes en el Altar. Esencia + oro." },
	[4] = { "Rango B... Tengo que contarte algo.", "La Gremio Oscura existe. Su líder, Vor, quiere esclavizar al Abismo.", "Bajá a las Profundidades. Ahí van a estar sus cultistas." },
	[5] = { "Rango A. Se llevaron a Kael.", "Vor necesita a alguien como ustedes dos para su ritual.", "Alcanzá el rango S y vas a poder entrar a su Ciudadela." },
	[6] = { "Rango S. Ya estás listo.", "La Ciudadela de Vor está abierta. Termina esto.", "Pase lo que pase... sos más que el Abismo." },
	[7] = { "SS... ya no sé si sos humano o Abismo.", "Pero seguís siendo mi alumno." },
	[8] = { "SSS. Leyenda viviente de Aetheron.", "Nadie llegó tan lejos. Nadie." },
}

Story.Kael = {
	[1] = { "¿Otro Despierto? No te metas en mi camino, novato." },
	[2] = { "Sentís lo mismo que yo, ¿no? Ese susurro en los sueños.", "Te reto: el que llegue primero a rango C es el mejor cazador." },
	[3] = { "No está mal... para ser un E de hace poco.", "Los cazadores desaparecidos... algo los está llamando." },
	[4] = { "Escuché que la Gremio Oscura busca Despiertos.", "Si me pasa algo, terminá lo que empezamos." },
	[5] = { "..." },
	[6] = { "(Kael fue capturado por Vor. Rescatalo en la Ciudadela.)" },
	[7] = { "Me salvaste. Te debo la vida, compañero." },
	[8] = { "Somos el Abismo y la humanidad a la vez. Juntos." },
}

-- Susurros de Vex al subir de rango
Story.VexRankUp = {
	[2] = "Rango D... El Abismo sonríe. Seguí bajando.",
	[3] = "Rango C. Tus recuerdos están en las profundidades.",
	[4] = "Rango B. ¿Notaste que tu aura se oscurece?",
	[5] = "Rango A. Vor te teme. Por eso se llevó al otro.",
	[6] = "Rango S. Ahora lo sabés: vos y el Abismo son uno.",
	[7] = "Rango SS. El poder te reconoce como su dueño.",
	[8] = "Rango SSS. Ya no hay nada más profundo que vos.",
}

Story.VorIntro = {
	"¿Viniste a salvar al otro Despierto?",
	"Ustedes son fragmentos del Abismo con forma humana.",
	"Con su poder voy a encadenarlo para siempre. ¡De rodillas!",
}

Story.VorDefeat = "Imposible... el Abismo... te eligió a vos..."

return Story
