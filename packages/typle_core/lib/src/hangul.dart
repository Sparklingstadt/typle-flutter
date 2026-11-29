/// ハングルの音節と字母（Unicode の算術による合成・分解の定数）。
const hangulSBase = 0xAC00;
const hangulLBase = 0x1100;
const hangulVBase = 0x1161;
const hangulTBase = 0x11A7;
const hangulLCount = 19;
const hangulVCount = 21;
const hangulTCount = 28;
const hangulSCount = hangulLCount * hangulVCount * hangulTCount;
