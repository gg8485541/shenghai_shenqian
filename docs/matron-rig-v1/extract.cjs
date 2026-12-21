// Usage: node extract.cjs with sharp installed.
const sharp=require('sharp')
const fs=require('node:fs')
fs.mkdirSync('parts',{recursive:true})
const crop=([left,top,width,height])=>sharp('matron.png').extract({left,top,width,height})
async function extract(){
 const body=[[0,0,580,600],[0,600,610,300],[0,900,704,354]]
 const layers=await Promise.all(body.map(async r=>({left:0,top:r[1],input:await crop(r).png().toBuffer()})))
 await sharp({create:{width:704,height:1254,channels:4,background:'#00000000'}}).composite(layers).png().toFile('parts/body.png')
 const boxes={upper:[603,62,638,234],pump:[610,318,634,272],open:[620,599,618,287],grip:[721,889,520,305]}
 for(const [key,rect] of Object.entries(boxes))await crop(rect).png().toFile('parts/'+key+'.png')
}
extract()
