import {queue,deliver} from '../lib/alerts.js'
export default queue.handleNodeCallback(deliver)
