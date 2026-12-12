// Appended to the JXA source by tests/test.zsh. All fixtures are in memory.
function testSelection() {
    var n = 0
    var uuid = '01234567-89ab-cdef-0123-456789abcdef'
    var video = root + 'aerials/videos/' + uuid.toUpperCase() + '.mov'
    function choice(id) {
        var data = $.NSPropertyListSerialization.dataWithPropertyListFormatOptionsError(
            $({ assetID: id }), 200, 0, Ref())
        return { Provider: 'com.apple.wallpaper.choice.aerials', Configuration: data }
    }
    function selection(item, type) {
        var content = { Choices: [item], Shuffle: '$null' }
        var all = { Type: type || 'linked' }
        all[type === 'individual' ? 'Desktop' : 'Linked'] = { Content: content }
        return { AllSpacesAndDisplays: all, Spaces: {}, Displays: {} }
    }
    function check(name, actual, expected) {
        if (actual !== expected) throw Error('Failed: ' + name)
        n++
    }
    check('linked video', selectedVideo($(selection(choice(uuid)))), video)
    check('separate desktop', selectedVideo($(selection(choice(uuid), 'individual'))), video)
    check('default', selectedVideo($(selection({ Provider: 'default' }))), bundledMovie())
    check('still picture', selectedVideo($(selection({ Provider: 'com.apple.wallpaper.choice.image' }))), '')
    check('unknown ID', selectedVideo($(selection(choice('../movie')))), '')
    check('no config', selectedVideo($(selection({ Provider: 'com.apple.wallpaper.choice.aerials' }))), '')
    var a = selection(choice(uuid))
    a.Spaces = { custom: {} }
    check('per Space', selectedVideo($(a)), '')
    var b = selection(choice(uuid))
    b.Displays = { external: {} }
    check('per display', selectedVideo($(b)), '')
    var c = selection(choice(uuid))
    c.AllSpacesAndDisplays.Linked.Content.Shuffle = { frequency: 30 }
    check('shuffle', selectedVideo($(c)), '')
    var d = selection(choice(uuid))
    d.AllSpacesAndDisplays.Linked.Content.Choices.push(choice(uuid))
    check('multiple choices', selectedVideo($(d)), '')
    check('missing file', openMovie('/dev/null/no-movie.mov'), null)
    return n + ' selection checks passed.'
}

run = testSelection
