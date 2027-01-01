// This project's settings for the /deploy skill, which copies a branch's committed files into the live
// folder. The skill is shared between projects, so this file names this one's folder among the machine's
// live folders, which git config deploy.liveRoot says where to find.
//
// There is nothing to build: the calculator is one page, and goes live as index.html, so that the
// folder's own address opens it.
export default {
  liveName: 'video-encoding',
  copy: { 'encoding.html': 'index.html' },
}
